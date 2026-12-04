import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:spesa_veloce/backup.dart';
import 'package:spesa_veloce/format.dart';
import 'package:spesa_veloce/l10n.dart';
import 'package:spesa_veloce/models.dart';
import 'package:spesa_veloce/stats.dart';
import 'package:spesa_veloce/storage.dart';
import 'package:spesa_veloce/store.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

Expense exp(String id, int cents, DateTime d,
        {String cat = 'groceries', String desc = '', String? rec}) =>
    Expense(
        id: id, amountCents: cents, categoryId: cat, date: d, description: desc, recurringId: rec);

CsvLabels labels(S s, Store store) =>
    CsvLabels(s.csvHeaders, (id) => s.categoryName(store.category(id)), s.method);

void main() {
  setUpAll(() async {
    sqfliteFfiInit();
    await initializeDateFormatting();
  });

  var now = DateTime(2026, 3, 10, 15);
  late Storage storage;
  late Store store;
  setUp(() async {
    Intl.defaultLocale = 'it_IT';
    now = DateTime(2026, 3, 10, 15);
    storage = await Storage.open(
        factory: databaseFactoryFfiNoIsolate, path: inMemoryDatabasePath);
    store = Store(storage, clock: () => now);
    await store.load();
  });
  tearDown(() => storage.close());

  test('amounts', () {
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

  test('dates', () {
    expect(parseAnyDay('05/03/2024'), DateTime(2024, 3, 5));
    expect(parseAnyDay('5-3-24'), DateTime(2024, 3, 5));
    expect(() => parseAnyDay('31/02/2024'), throwsFormatException);
    expect(addMonths(DateTime(2026, 1, 31), 1), DateTime(2026, 2, 28));
    expect(addMonths(DateTime(2026, 1, 31), 2), DateTime(2026, 3, 31));
    expect(addMonths(DateTime(2025, 12, 5), 1), DateTime(2026, 1, 5));
  });

  test('formats follow the language', () {
    expect(euro(123456), '1.234,56 €');
    expect(weekdayName(1), 'Lunedì');
    Intl.defaultLocale = 'en_US';
    expect(euro(123456), '€1,234.56');
    expect(weekdayName(1), 'Monday');
    expect(amountInput(1250), '12.50');
    expect(const S(false).categoryName(defaultCategories.first), 'Groceries');
    expect(const S(true).categoryName(defaultCategories.first), 'Alimentari');
    expect(
        const S(true).categoryName(const Category(
            id: 'groceries', name: 'Spesa', icon: 'cart', colorSlot: 0)),
        'Spesa');
  });

  test('saves, edits, deletes and reads back from the database', () async {
    await store.saveExpense(exp('a', 1000, DateTime(2026, 3, 1)));
    await store.saveExpense(exp('b', 500, DateTime(2026, 3, 5)));
    await store.saveExpense(exp('a', 1500, DateTime(2026, 3, 1)));
    await store.deleteExpense('b');
    final again = Store(storage, clock: () => now);
    await again.load();
    expect(again.expenses.single.amountCents, 1500);
  });

  test('recurring: backlog, no duplicates, end of month', () async {
    await store.saveRecurring(Recurring(
      id: 'r',
      description: 'Rent',
      amountCents: 70000,
      categoryId: 'home',
      method: PaymentMethod.transfer,
      frequency: Frequency.monthly,
      start: DateTime(2026, 1, 31),
    ));
    expect(store.expenses.map((e) => e.date), [DateTime(2026, 2, 28), DateTime(2026, 1, 31)]);
    await store.load();
    expect(store.expenses.length, 2);
    now = DateTime(2026, 3, 31);
    await store.generateRecurring();
    expect(store.expenses.first.date, DateTime(2026, 3, 31));
    // Pause and resume: the paused period is not recovered.
    await store.saveRecurring(store.recurring.single.copyWith(active: false));
    now = DateTime(2026, 6, 15);
    await store.generateRecurring();
    await store.saveRecurring(store.recurring.single.copyWith(active: true));
    expect(store.expenses.length, 3);
    expect(store.recurring.single.next, DateTime(2026, 6, 30));
  });

  test('deleting a category moves its expenses to Other', () async {
    await store.saveExpense(exp('a', 1000, DateTime(2026, 3, 1), cat: 'leisure'));
    await store.deleteCategory('leisure');
    expect(store.expenses.single.categoryId, otherCategoryId);
    expect(store.categories.any((c) => c.id == 'leisure'), isFalse);
  });

  test('JSON backup: round trip, merge, broken files', () async {
    await store.saveExpense(exp('a', 1234, DateTime(2026, 3, 1), desc: 'Però; "ok"\nà'));
    await store.setSetting('monthlyBudget', '100000');
    await store.setSetting('language', 'en');
    final json = store.backup().toJson();
    await store.wipe();
    expect(store.expenses, isEmpty);
    expect(store.monthlyBudget, isNull);
    expect(store.language, 'en');
    await store.replaceWith(Backup.fromJson(json));
    expect(store.expenses.single.description, 'Però; "ok"\nà');
    expect(store.monthlyBudget, 100000);
    await store.saveExpense(exp('b', 1, DateTime(2026, 3, 2)));
    expect(await store.mergeWith(Backup.fromJson(json)), 0);
    expect(store.expenses.length, 2);

    final errors = {
      '{}': ImportError.notBackup,
      '[]': ImportError.corrupt,
      'x': ImportError.corrupt,
      '{"app":"spesa_veloce","version":3}': ImportError.newerVersion,
      '{"app":"spesa_veloce","version":2,"expenses":[{"id":"x"}]}': ImportError.corrupt,
      '{"app":"spesa_veloce","version":2,"recurring":[{"id":"x","amountCents":1,"categoryId":"a","frequency":"boh","start":"2026-01-01"}]}':
          ImportError.corrupt,
    };
    errors.forEach((source, error) {
      expect(() => Backup.fromJson(source),
          throwsA(isA<ImportException>().having((e) => e.error, 'error', error)),
          reason: source);
    });
  });

  test('invalid imported settings fall back to defaults', () async {
    await store.replaceWith(Backup.fromJson(
        '{"app":"spesa_veloce","version":2,"settings":{"themeMode":"x","language":"fr","monthlyBudget":"0"}}'));
    expect(store.themeMode, 'system');
    expect(store.language, 'system');
    expect(store.monthlyBudget, isNull);
  });

  test('1.0 backup with Italian identifiers', () async {
    const v1 = '{"app":"spesa_veloce","version":1,'
        '"categories":[{"id":"alimentari","name":"Alimentari","icon":"cart","colorSlot":5,"position":0},'
        '{"id":"casa","name":"Casa mia","icon":"home","colorSlot":0,"position":1}],'
        '"expenses":[{"id":"e1","amountCents":500,"categoryId":"alimentari","date":"2026-03-01","description":"","method":"contanti"}],'
        '"recurring":[{"id":"r1","description":"Affitto","amountCents":70000,"categoryId":"casa","method":"bonifico","frequency":"mensile","start":"2026-04-01","generated":0,"active":1}],'
        '"settings":{}}';
    final b = Backup.fromJson(v1);
    expect(b.categories.map((c) => (c.id, c.name)), [('groceries', ''), ('home', 'Casa mia')]);
    expect(b.expenses.single.categoryId, 'groceries');
    expect(b.expenses.single.method, PaymentMethod.cash);
    expect(b.recurring.single.frequency, Frequency.monthly);
    expect(b.recurring.single.categoryId, 'home');
    expect(await store.mergeWith(b), 1);
    expect(store.categories.length, defaultCategories.length);
  });

  test('upgrades a 1.0 database', () async {
    final dir = await Directory.systemTemp.createTemp('spesa');
    final path = '${dir.path}/v1.db';
    final f = databaseFactoryFfiNoIsolate;
    final old = await f.openDatabase(path,
        options: OpenDatabaseOptions(
          version: 1,
          onCreate: (db, _) async {
            await db.execute('CREATE TABLE categories(id TEXT PRIMARY KEY, name TEXT NOT NULL, '
                'icon TEXT NOT NULL, colorSlot INTEGER NOT NULL, budgetCents INTEGER, position INTEGER NOT NULL)');
            await db.execute('CREATE TABLE expenses(id TEXT PRIMARY KEY, amountCents INTEGER NOT NULL, '
                'categoryId TEXT NOT NULL, date TEXT NOT NULL, description TEXT NOT NULL, method TEXT NOT NULL, recurringId TEXT)');
            await db.execute('CREATE TABLE recurring(id TEXT PRIMARY KEY, description TEXT NOT NULL, '
                'amountCents INTEGER NOT NULL, categoryId TEXT NOT NULL, method TEXT NOT NULL, frequency TEXT NOT NULL, '
                'start TEXT NOT NULL, generated INTEGER NOT NULL, active INTEGER NOT NULL)');
            await db.execute('CREATE TABLE settings(key TEXT PRIMARY KEY, value TEXT NOT NULL)');
          },
        ));
    await old.insert('categories',
        {'id': 'svago', 'name': 'Svago', 'icon': 'movie', 'colorSlot': 6, 'budgetCents': 5000, 'position': 0});
    await old.insert('categories',
        {'id': 'altro', 'name': 'Varie', 'icon': 'other', 'colorSlot': 0, 'position': 1});
    await old.insert('categories',
        {'id': 'xyz', 'name': 'Giardino', 'icon': 'other', 'colorSlot': 2, 'position': 2});
    await old.insert('expenses', {
      'id': 'e1', 'amountCents': 900, 'categoryId': 'svago', 'date': '2026-03-02',
      'description': 'Cinema', 'method': 'app', 'recurringId': null,
    });
    await old.insert('recurring', {
      'id': 'r1', 'description': 'Palestra', 'amountCents': 3000, 'categoryId': 'xyz',
      'method': 'carta', 'frequency': 'settimanale', 'start': '2026-03-20', 'generated': 0, 'active': 1,
    });
    await old.close();

    final upgraded = await Storage.open(factory: f, path: path);
    final s = Store(upgraded, clock: () => now);
    await s.load();
    expect(s.categories.map((c) => (c.id, c.name, c.budgetCents)),
        [('leisure', '', 5000), ('other', 'Varie', null), ('xyz', 'Giardino', null)]);
    expect(s.expenses.single.categoryId, 'leisure');
    expect(s.expenses.single.method, PaymentMethod.online);
    expect(s.recurring.single.frequency, Frequency.weekly);
    expect(s.recurring.single.method, PaymentMethod.card);
    await upgraded.close();
    await dir.delete(recursive: true);
  });

  test('CSV: round trip without duplicates, in both languages', () async {
    await store.saveExpense(exp('a', 123456, DateTime(2026, 3, 1), desc: 'One; "two"\nthree'));
    await store.saveExpense(exp('b', 120, DateTime(2026, 3, 2), desc: 'Coffee'));
    await store.saveExpense(exp('c', 120, DateTime(2026, 3, 2), desc: 'Coffee'));
    for (final (locale, s) in [('it_IT', const S(true)), ('en_US', const S(false))]) {
      Intl.defaultLocale = locale;
      final csv = expensesToCsv(store.expenses, labels(s, store));
      expect(csv.split('\r\n').first, contains(s.csvHeaders.first), reason: locale);
      final r = parseCsv(csv);
      expect(r.badLines, isEmpty, reason: locale);
      expect(r.rows.length, 3, reason: locale);
      expect(await store.importCsv(r.rows), 0, reason: locale);
    }
    final r = parseCsv(expensesToCsv(store.expenses, labels(const S(false), store)));
    await store.wipe();
    expect(await store.importCsv(r.rows), 3);
    expect(total(store.expenses), 123696);
    expect(store.expenses.last.description, 'One; "two"\nthree');
    expect(store.expenses.last.categoryId, 'groceries');
  });

  test('external CSV: new category, Italian names and invalid lines', () async {
    final r = parseCsv('Data,Importo,Categoria,Metodo\n05/03/2026,"12,50",Giardino,Contanti\n'
        '06/03/2026,3,Alimentari,Carta\nboh,3,X,\n06/03/2026,-4,X,\n');
    expect(r.badLines, [4, 5]);
    expect(r.rows.first.method, PaymentMethod.cash);
    expect(await store.importCsv(r.rows), 2);
    expect(store.expenses.map((e) => e.categoryId), contains('groceries'));
    final garden = store.expenses.firstWhere((e) => e.categoryId != 'groceries');
    expect(store.category(garden.categoryId).name, 'Giardino');
    expect(() => parseCsv('a;b\n1;2'),
        throwsA(isA<ImportException>().having((e) => e.error, 'error', ImportError.missingColumns)));
  });

  test('statistics', () {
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
    // 73000 recorded plus 300 a day for the 21 days left.
    expect(monthForecast(es, [], DateTime(2026, 3, 10)), 73000 + 300 * 21);
    expect(
        monthForecast(
            es,
            [
              Recurring(
                  id: 'x',
                  description: '',
                  amountCents: 999,
                  categoryId: 'home',
                  method: PaymentMethod.card,
                  frequency: Frequency.weekly,
                  start: DateTime(2026, 3, 20)),
            ],
            DateTime(2026, 3, 10)),
        73000 + 300 * 21 + 999 * 2);
  });
}
