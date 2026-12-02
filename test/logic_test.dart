import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:spesa_veloce/backup.dart';
import 'package:spesa_veloce/format.dart';
import 'package:spesa_veloce/models.dart';
import 'package:spesa_veloce/stats.dart';
import 'package:spesa_veloce/storage.dart';
import 'package:spesa_veloce/store.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

Expense exp(String id, int cents, DateTime d,
        {String cat = 'alimentari', String desc = '', String? rec}) =>
    Expense(
        id: id, amountCents: cents, categoryId: cat, date: d, description: desc, recurringId: rec);

void main() {
  setUpAll(() async {
    sqfliteFfiInit();
    await initializeDateFormatting('it_IT');
  });

  var now = DateTime(2026, 3, 10, 15);
  late Storage storage;
  late Store store;
  setUp(() async {
    now = DateTime(2026, 3, 10, 15);
    storage = await Storage.open(
        factory: databaseFactoryFfiNoIsolate, path: inMemoryDatabasePath);
    store = Store(storage, clock: () => now);
    await store.load();
  });
  tearDown(() => storage.close());

  test('importi', () {
    expect(parseAmount('12,5'), 1250);
    expect(parseAmount('12.50'), 1250);
    expect(parseAmount('€ 1.234,56'), 123456);
    expect(parseAmount('1,234.56'), 123456);
    expect(parseAmount('1.234'), 123400);
    expect(parseAmount('1.234.567'), 123456700);
    expect(parseAmount('7'), 700);
    expect(parseAmount('12,'), 1200);
    for (final bad in ['', '0', '-5', 'abc', '1,2345', '9999999999']) {
      expect(parseAmount(bad), isNull, reason: bad);
    }
  });

  test('date', () {
    expect(parseAnyDay('05/03/2024'), DateTime(2024, 3, 5));
    expect(parseAnyDay('5-3-24'), DateTime(2024, 3, 5));
    expect(() => parseAnyDay('31/02/2024'), throwsFormatException);
    expect(addMonths(DateTime(2026, 1, 31), 1), DateTime(2026, 2, 28));
    expect(addMonths(DateTime(2026, 1, 31), 2), DateTime(2026, 3, 31));
    expect(addMonths(DateTime(2025, 12, 5), 1), DateTime(2026, 1, 5));
  });

  test('salva, modifica, elimina e rilegge dal database', () async {
    await store.saveExpense(exp('a', 1000, DateTime(2026, 3, 1)));
    await store.saveExpense(exp('b', 500, DateTime(2026, 3, 5)));
    await store.saveExpense(exp('a', 1500, DateTime(2026, 3, 1)));
    await store.deleteExpense('b');
    final again = Store(storage, clock: () => now);
    await again.load();
    expect(again.expenses.single.amountCents, 1500);
  });

  test('ricorrenze: arretrati, nessun doppione, fine mese', () async {
    await store.saveRecurring(Recurring(
      id: 'r',
      description: 'Affitto',
      amountCents: 70000,
      categoryId: 'casa',
      method: PaymentMethod.bonifico,
      frequency: Frequency.mensile,
      start: DateTime(2026, 1, 31),
    ));
    expect(store.expenses.map((e) => e.date), [DateTime(2026, 2, 28), DateTime(2026, 1, 31)]);
    await store.load();
    expect(store.expenses.length, 2);
    now = DateTime(2026, 3, 31);
    await store.generateRecurring();
    expect(store.expenses.first.date, DateTime(2026, 3, 31));
    // Pausa e ripresa: il periodo in pausa non viene recuperato.
    await store.saveRecurring(store.recurring.single.copyWith(active: false));
    now = DateTime(2026, 6, 15);
    await store.generateRecurring();
    await store.saveRecurring(store.recurring.single.copyWith(active: true));
    expect(store.expenses.length, 3);
    expect(store.recurring.single.next, DateTime(2026, 6, 30));
  });

  test('eliminare una categoria sposta le spese in Altro', () async {
    await store.saveExpense(exp('a', 1000, DateTime(2026, 3, 1), cat: 'svago'));
    await store.deleteCategory('svago');
    expect(store.expenses.single.categoryId, otherCategoryId);
    expect(store.categories.any((c) => c.id == 'svago'), isFalse);
  });

  test('backup JSON: andata e ritorno, unione, file rotti', () async {
    await store.saveExpense(exp('a', 1234, DateTime(2026, 3, 1), desc: 'Però; "ok"\nà'));
    await store.setSetting('monthlyBudget', '100000');
    final json = store.backup().toJson();
    await store.wipe();
    expect(store.expenses, isEmpty);
    expect(store.monthlyBudget, isNull);
    await store.replaceWith(Backup.fromJson(json));
    expect(store.expenses.single.description, 'Però; "ok"\nà');
    expect(store.monthlyBudget, 100000);
    await store.saveExpense(exp('b', 1, DateTime(2026, 3, 2)));
    expect(await store.mergeWith(Backup.fromJson(json)), 0);
    expect(store.expenses.length, 2);

    for (final bad in [
      '{}',
      '[]',
      'x',
      '{"app":"spesa_veloce","version":2}',
      '{"app":"spesa_veloce","version":1,"expenses":[{"id":"x"}]}',
      '{"app":"spesa_veloce","version":1,"recurring":[{"id":"x","amountCents":1,"categoryId":"a","frequency":"boh","start":"2026-01-01"}]}',
    ]) {
      expect(() => Backup.fromJson(bad), throwsFormatException, reason: bad);
    }
  });

  test('CSV: andata e ritorno senza doppioni', () async {
    await store.saveExpense(exp('a', 123456, DateTime(2026, 3, 1), desc: 'Un; "due"\ntre'));
    await store.saveExpense(exp('b', 120, DateTime(2026, 3, 2), desc: 'Caffè'));
    await store.saveExpense(exp('c', 120, DateTime(2026, 3, 2), desc: 'Caffè'));
    final csv = expensesToCsv(store.expenses, (id) => store.category(id).name);
    final r = parseCsv(csv);
    expect(r.badLines, isEmpty);
    expect(r.rows.length, 3);
    expect(await store.importCsv(r.rows), 0);
    await store.wipe();
    expect(await store.importCsv(r.rows), 3);
    expect(total(store.expenses), 123696);
    expect(store.expenses.last.description, 'Un; "due"\ntre');
  });

  test('CSV esterno: categoria nuova e righe non valide', () async {
    final r = parseCsv(
        'Data,Importo,Categoria\n05/03/2026,"12,50",Giardino\nboh,3,X\n06/03/2026,-4,X\n');
    expect(r.badLines, [3, 4]);
    expect(await store.importCsv(r.rows), 1);
    expect(store.category(store.expenses.single.categoryId).name, 'Giardino');
    expect(() => parseCsv('a;b\n1;2'), throwsFormatException);
  });

  test('statistiche', () {
    final es = [
      exp('1', 1000, DateTime(2026, 1, 10)),
      exp('2', 3000, DateTime(2026, 3, 2)),
      exp('3', 70000, DateTime(2026, 3, 1), rec: 'r'),
      exp('4', 500, DateTime(2025, 3, 1)),
    ];
    final m = monthlyTotals(es, 2026);
    expect(m.sublist(0, 4), [1000, 0, 73000, 0]);
    expect(monthlyAverage(m, 2026, DateTime(2026, 3, 10)), (74000 / 3).round());
    expect(cumulativeMonth(es, DateTime(2026, 3), 3), [70000, 73000, 73000]);
    expect(cumulativeYear(es, 2026, 3), [1000, 1000, 74000]);
    // 73000 registrati + 300/giorno per i 21 giorni rimasti.
    expect(monthForecast(es, [], DateTime(2026, 3, 10)), 73000 + 300 * 21);
    expect(
        monthForecast(
            es,
            [
              Recurring(
                  id: 'x',
                  description: '',
                  amountCents: 999,
                  categoryId: 'casa',
                  method: PaymentMethod.carta,
                  frequency: Frequency.settimanale,
                  start: DateTime(2026, 3, 20)),
            ],
            DateTime(2026, 3, 10)),
        73000 + 300 * 21 + 999 * 2);
  });
}
