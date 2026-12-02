import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import 'models.dart';

class AppData {
  AppData({
    required this.categories,
    required this.expenses,
    required this.recurring,
    required this.settings,
  });

  final List<Category> categories;
  final List<Expense> expenses;
  final List<Recurring> recurring;
  final Map<String, String> settings;
}

/// Database SQLite locale.
class Storage {
  Storage._(this._db);
  final Database _db;

  static Future<Storage> open({DatabaseFactory? factory, String? path}) async {
    final f = factory ?? databaseFactory;
    final file = path ?? p.join(await f.getDatabasesPath(), 'spesa_veloce.db');
    final db = await f.openDatabase(
      file,
      options: OpenDatabaseOptions(version: 1, onCreate: _create),
    );
    return Storage._(db);
  }

  static Future<void> _create(Database db, int version) async {
    await db.execute('''CREATE TABLE categories(
      id TEXT PRIMARY KEY, name TEXT NOT NULL, icon TEXT NOT NULL,
      colorSlot INTEGER NOT NULL, budgetCents INTEGER, position INTEGER NOT NULL)''');
    await db.execute('''CREATE TABLE expenses(
      id TEXT PRIMARY KEY, amountCents INTEGER NOT NULL, categoryId TEXT NOT NULL,
      date TEXT NOT NULL, description TEXT NOT NULL, method TEXT NOT NULL, recurringId TEXT)''');
    await db.execute('''CREATE TABLE recurring(
      id TEXT PRIMARY KEY, description TEXT NOT NULL, amountCents INTEGER NOT NULL,
      categoryId TEXT NOT NULL, method TEXT NOT NULL, frequency TEXT NOT NULL,
      start TEXT NOT NULL, generated INTEGER NOT NULL, active INTEGER NOT NULL)''');
    await db.execute('CREATE TABLE settings(key TEXT PRIMARY KEY, value TEXT NOT NULL)');
    for (final c in defaultCategories) {
      await db.insert('categories', c.toMap());
    }
  }

  Future<AppData> load() async => AppData(
        categories: [
          for (final m in await _db.query('categories', orderBy: 'position'))
            Category.fromMap(m),
        ],
        expenses: [for (final m in await _db.query('expenses')) Expense.fromMap(m)],
        recurring: [for (final m in await _db.query('recurring')) Recurring.fromMap(m)],
        settings: {
          for (final m in await _db.query('settings'))
            m['key'] as String: m['value'] as String,
        },
      );

  /// Scrive tutto in una sola transazione: o passa tutto, o niente.
  Future<void> write({
    Iterable<Category> categories = const [],
    Iterable<Expense> expenses = const [],
    Iterable<Recurring> recurring = const [],
    Map<String, String> settings = const {},
    Iterable<String> deleteExpenses = const [],
    Iterable<String> deleteCategories = const [],
    Iterable<String> deleteRecurring = const [],
    bool wipeFirst = false,
  }) =>
      _db.transaction((t) async {
        final b = t.batch();
        if (wipeFirst) {
          for (final table in ['expenses', 'categories', 'recurring', 'settings']) {
            b.delete(table);
          }
        }
        void del(String table, Iterable<String> ids) {
          for (final id in ids) {
            b.delete(table, where: 'id = ?', whereArgs: [id]);
          }
        }

        void put(String table, Map<String, Object?> m) =>
            b.insert(table, m, conflictAlgorithm: ConflictAlgorithm.replace);

        del('expenses', deleteExpenses);
        del('categories', deleteCategories);
        del('recurring', deleteRecurring);
        for (final c in categories) {
          put('categories', c.toMap());
        }
        for (final e in expenses) {
          put('expenses', e.toMap());
        }
        for (final r in recurring) {
          put('recurring', r.toMap());
        }
        settings.forEach((k, v) => put('settings', {'key': k, 'value': v}));
        await b.commit(noResult: true);
      });

  Future<void> close() => _db.close();
}
