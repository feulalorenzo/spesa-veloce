/// Data written by version 1.0 used Italian identifiers. These maps and
/// functions convert it, both in the database upgrade and when importing a
/// 1.0 backup.
library;

const legacyMethods = {
  'carta': 'card',
  'contanti': 'cash',
  'bonifico': 'transfer',
  'app': 'online',
};

const legacyFrequencies = {
  'settimanale': 'weekly',
  'mensile': 'monthly',
  'annuale': 'yearly',
};

/// Old built-in category id -> (new id, old Italian name).
const legacyCategories = {
  'alimentari': ('groceries', 'Alimentari'),
  'casa': ('home', 'Casa e bollette'),
  'ristoranti': ('dining', 'Bar e ristoranti'),
  'trasporti': ('transport', 'Trasporti'),
  'salute': ('health', 'Salute'),
  'svago': ('leisure', 'Svago'),
  'shopping': ('shopping', 'Shopping'),
  'viaggi': ('travel', 'Viaggi'),
  'abbonamenti': ('subscriptions', 'Abbonamenti'),
  'altro': ('other', 'Altro'),
};

String _categoryId(Object? id) => legacyCategories[id]?.$1 ?? id as String;

/// A built-in category keeps its custom name only if it was renamed.
Map<String, Object?> migrateCategory(Map<String, Object?> m) {
  final old = legacyCategories[m['id']];
  if (old == null) return m;
  return {...m, 'id': old.$1, 'name': m['name'] == old.$2 ? '' : m['name']};
}

Map<String, Object?> migrateExpense(Map<String, Object?> m) => {
      ...m,
      'categoryId': _categoryId(m['categoryId']),
      'method': legacyMethods[m['method']] ?? m['method'],
    };

Map<String, Object?> migrateRecurring(Map<String, Object?> m) => {
      ...migrateExpense(m),
      'frequency': legacyFrequencies[m['frequency']] ?? m['frequency'],
    };
