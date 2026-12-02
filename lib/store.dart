import 'dart:math';

import 'package:flutter/widgets.dart';

import 'backup.dart';
import 'format.dart';
import 'models.dart';
import 'storage.dart';

String newId() =>
    DateTime.now().microsecondsSinceEpoch.toRadixString(36) +
    Random.secure().nextInt(1 << 31).toRadixString(36);

/// Stato dell'app: scrive prima su disco e poi aggiorna la memoria.
class Store extends ChangeNotifier {
  Store(this._storage, {DateTime Function()? clock}) : _clock = clock ?? DateTime.now;

  final Storage _storage;
  final DateTime Function() _clock;

  DateTime get today => dayOnly(_clock());

  List<Category> categories = [];

  /// Dalla più recente alla più vecchia.
  List<Expense> expenses = [];
  List<Recurring> recurring = [];
  Map<String, String> _settings = {};
  Map<String, Category> _byId = {};

  Category category(String id) =>
      _byId[id] ?? _byId[otherCategoryId] ?? defaultCategories.last;

  int? get monthlyBudget => int.tryParse(_settings['monthlyBudget'] ?? '');
  String get themeMode => _settings['themeMode'] ?? 'system';
  DateTime? get lastBackup => DateTime.tryParse(_settings['lastBackup'] ?? '');

  Future<void> load() async {
    await _reload();
    await generateRecurring();
  }

  Future<void> _reload() async {
    final d = await _storage.load();
    categories = d.categories;
    _byId = {for (final c in categories) c.id: c};
    expenses = d.expenses..sort(_newestFirst);
    recurring = d.recurring..sort((a, b) => a.next.compareTo(b.next));
    _settings = d.settings;
    notifyListeners();
  }

  static int _newestFirst(Expense a, Expense b) {
    final c = b.date.compareTo(a.date);
    return c != 0 ? c : b.id.compareTo(a.id);
  }

  Future<void> saveExpense(Expense e) async {
    await _storage.write(expenses: [e]);
    expenses = [
      for (final x in expenses)
        if (x.id != e.id) x,
      e,
    ]..sort(_newestFirst);
    notifyListeners();
  }

  Future<void> deleteExpense(String id) async {
    await _storage.write(deleteExpenses: [id]);
    expenses = [
      for (final x in expenses)
        if (x.id != id) x,
    ];
    notifyListeners();
  }

  Future<void> saveCategory(Category c) async {
    await _storage.write(categories: [c]);
    await _reload();
  }

  /// Le spese e le ricorrenze collegate passano ad "Altro".
  Future<void> deleteCategory(String id) async {
    if (id == otherCategoryId) return;
    await _storage.write(
      deleteCategories: [id],
      expenses: [
        for (final e in expenses)
          if (e.categoryId == id) e.copyWith(categoryId: otherCategoryId),
      ],
      recurring: [
        for (final r in recurring)
          if (r.categoryId == id) r.copyWith(categoryId: otherCategoryId),
      ],
    );
    await _reload();
  }

  Future<void> saveRecurring(Recurring r) async {
    final old = recurring.where((x) => x.id == r.id).firstOrNull;
    var n = r;
    if (old != null && (old.start != r.start || old.frequency != r.frequency)) {
      // Cambio di calendario: riparte dalle scadenze future, niente doppioni.
      n = r
          .copyWith(generated: 0)
          .skipBefore(DateTime(today.year, today.month, today.day + 1));
    } else if (old != null && !old.active && r.active) {
      n = r.skipBefore(today);
    }
    await _storage.write(recurring: [n]);
    await _reload();
    await generateRecurring();
  }

  Future<void> deleteRecurring(String id) async {
    await _storage.write(deleteRecurring: [id]);
    await _reload();
  }

  Future<void>? _generating;

  /// Registra le spese ricorrenti scadute fino a oggi.
  Future<void> generateRecurring() =>
      _generating ??= _generate().whenComplete(() => _generating = null);

  Future<void> _generate() async {
    final newExpenses = <Expense>[];
    final updated = <Recurring>[];
    for (final r in recurring.where((r) => r.active)) {
      var n = r.generated;
      while (!r.occurrence(n).isAfter(today)) {
        newExpenses.add(Expense(
          // Id deterministico: la stessa scadenza non può duplicarsi.
          id: '${r.id}-${isoDay(r.occurrence(n))}',
          amountCents: r.amountCents,
          categoryId: r.categoryId,
          date: r.occurrence(n),
          description: r.description,
          method: r.method,
          recurringId: r.id,
        ));
        n++;
      }
      if (n != r.generated) updated.add(r.copyWith(generated: n));
    }
    if (updated.isEmpty) return;
    await _storage.write(expenses: newExpenses, recurring: updated);
    await _reload();
  }

  Future<void> setSetting(String key, String value) async {
    await _storage.write(settings: {key: value});
    _settings = {..._settings, key: value};
    notifyListeners();
  }

  Backup backup() => Backup(
        categories: categories,
        expenses: expenses,
        recurring: recurring,
        settings: {
          for (final k in ['monthlyBudget', 'themeMode'])
            if (_settings[k] != null) k: _settings[k]!,
        },
      );

  Future<void> replaceWith(Backup b) async {
    final hasOther = b.categories.any((c) => c.id == otherCategoryId);
    await _storage.write(
      wipeFirst: true,
      categories: [...b.categories, if (!hasOther) defaultCategories.last],
      expenses: b.expenses,
      recurring: b.recurring,
      settings: b.settings,
    );
    await load();
  }

  /// Aggiunge solo ciò che manca. Restituisce quante spese sono state aggiunte.
  Future<int> mergeWith(Backup b) async {
    final byName = {for (final c in categories) c.name.toLowerCase(): c.id};
    final remap = <String, String>{};
    final newCats = <Category>[];
    for (final c in b.categories) {
      if (_byId.containsKey(c.id)) continue;
      final same = byName[c.name.toLowerCase()];
      if (same != null) {
        remap[c.id] = same;
      } else {
        newCats.add(c);
      }
    }
    String map(String id) => remap[id] ?? id;
    final haveE = {for (final e in expenses) e.id};
    final haveR = {for (final r in recurring) r.id};
    final add = [
      for (final e in b.expenses)
        if (!haveE.contains(e.id)) e.copyWith(categoryId: map(e.categoryId)),
    ];
    await _storage.write(
      categories: newCats,
      expenses: add,
      recurring: [
        for (final r in b.recurring)
          if (!haveR.contains(r.id)) r.copyWith(categoryId: map(r.categoryId)),
      ],
    );
    await load();
    return add.length;
  }

  /// Importa righe CSV. Le righe già presenti non vengono duplicate, ma due
  /// spese davvero identiche nel file restano due.
  Future<int> importCsv(List<CsvRow> rows) async {
    final byName = {for (final c in categories) c.name.toLowerCase(): c.id};
    final newCats = <Category>[];
    String key(DateTime d, int cents, String cat, String desc) =>
        '${isoDay(d)}|$cents|$cat|${desc.trim().toLowerCase()}';
    final have = <String, int>{};
    for (final e in expenses) {
      final k = key(e.date, e.amountCents, e.categoryId, e.description);
      have[k] = (have[k] ?? 0) + 1;
    }
    final add = <Expense>[];
    for (final r in rows) {
      final name = r.category.trim();
      final id = name.isEmpty
          ? otherCategoryId
          : byName.putIfAbsent(name.toLowerCase(), () {
              final n = categories.length + newCats.length;
              final c = Category(
                  id: newId(), name: name, icon: 'other', colorSlot: n % 8, position: n);
              newCats.add(c);
              return c.id;
            });
      final k = key(r.date, r.amountCents, id, r.description);
      if ((have[k] ?? 0) > 0) {
        have[k] = have[k]! - 1;
        continue;
      }
      add.add(Expense(
        id: newId(),
        amountCents: r.amountCents,
        categoryId: id,
        date: r.date,
        description: r.description,
        method: r.method,
      ));
    }
    await _storage.write(categories: newCats, expenses: add);
    await _reload();
    return add.length;
  }

  Future<void> wipe() => replaceWith(const Backup(
      categories: defaultCategories, expenses: [], recurring: [], settings: {}));
}

class StoreScope extends InheritedNotifier<Store> {
  const StoreScope({super.key, required Store store, required super.child})
      : super(notifier: store);

  static Store of(BuildContext c) =>
      c.dependOnInheritedWidgetOfExactType<StoreScope>()!.notifier!;

  /// Senza iscriversi agli aggiornamenti.
  static Store read(BuildContext c) =>
      c.getInheritedWidgetOfExactType<StoreScope>()!.notifier!;
}
