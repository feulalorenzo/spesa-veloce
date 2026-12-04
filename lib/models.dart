import 'format.dart';
import 'legacy.dart';

/// An expense category. [colorSlot] indexes the palette in theme.dart.
class Category {
  const Category({
    required this.id,
    required this.name,
    required this.icon,
    required this.colorSlot,
    this.budgetCents,
    this.position = 0,
  });

  final String id;

  /// Empty for a built-in category that was never renamed: its name then
  /// follows the app language (see [defaultCategoryNames]).
  final String name;
  final String icon;
  final int colorSlot;

  /// Optional monthly budget.
  final int? budgetCents;
  final int position;

  /// Every name this category answers to, in lower case, for matching
  /// imported data.
  Iterable<String> get aliases => name.isNotEmpty
      ? [name.toLowerCase()]
      : [for (final n in defaultCategoryNames[id] ?? const <String>[]) n.toLowerCase()];

  Map<String, Object?> toMap() => {
        'id': id,
        'name': name,
        'icon': icon,
        'colorSlot': colorSlot,
        'budgetCents': budgetCents,
        'position': position,
      };

  factory Category.fromMap(Map<String, Object?> m) => Category(
        id: m['id'] as String,
        name: m['name'] as String,
        icon: m['icon'] as String,
        colorSlot: m['colorSlot'] as int,
        budgetCents: m['budgetCents'] as int?,
        position: m['position'] as int? ?? 0,
      );
}

class Expense {
  const Expense({
    required this.id,
    required this.amountCents,
    required this.categoryId,
    required this.date,
    this.description = '',
    this.method = PaymentMethod.card,
    this.recurringId,
  });

  final String id;
  final int amountCents;
  final String categoryId;

  /// Day only, no time of day.
  final DateTime date;
  final String description;
  final PaymentMethod method;
  final String? recurringId;

  Expense copyWith({String? categoryId}) => Expense(
        id: id,
        amountCents: amountCents,
        categoryId: categoryId ?? this.categoryId,
        date: date,
        description: description,
        method: method,
        recurringId: recurringId,
      );

  Map<String, Object?> toMap() => {
        'id': id,
        'amountCents': amountCents,
        'categoryId': categoryId,
        'date': isoDay(date),
        'description': description,
        'method': method.name,
        'recurringId': recurringId,
      };

  factory Expense.fromMap(Map<String, Object?> m) => Expense(
        id: m['id'] as String,
        amountCents: m['amountCents'] as int,
        categoryId: m['categoryId'] as String,
        date: parseIsoDay(m['date'] as String),
        description: m['description'] as String? ?? '',
        method: PaymentMethod.parse(m['method'] as String?),
        recurringId: m['recurringId'] as String?,
      );
}

enum PaymentMethod {
  card('Card', 'Carta'),
  cash('Cash', 'Contanti'),
  transfer('Bank transfer', 'Bonifico'),
  online('App / online', 'App / online');

  const PaymentMethod(this.en, this.it);
  final String en;
  final String it;

  /// Accepts the stored name, the 1.0 name and the label in either language.
  static PaymentMethod parse(String? s) {
    final v = (s ?? '').trim().toLowerCase();
    final name = legacyMethods[v] ?? v;
    return values.firstWhere(
      (m) => m.name == name || m.en.toLowerCase() == v || m.it.toLowerCase() == v,
      orElse: () => card,
    );
  }
}

enum Frequency {
  weekly('Every week', 'Ogni settimana'),
  monthly('Every month', 'Ogni mese'),
  yearly('Every year', 'Ogni anno');

  const Frequency(this.en, this.it);
  final String en;
  final String it;

  static Frequency parse(String s) => values.byName(legacyFrequencies[s] ?? s);
}

/// A recurring expense. The n-th occurrence is always computed from [start],
/// so a rent due on the 31st goes back to the 31st after February.
class Recurring {
  const Recurring({
    required this.id,
    required this.description,
    required this.amountCents,
    required this.categoryId,
    required this.method,
    required this.frequency,
    required this.start,
    this.generated = 0,
    this.active = true,
  });

  final String id;
  final String description;
  final int amountCents;
  final String categoryId;
  final PaymentMethod method;
  final Frequency frequency;
  final DateTime start;

  /// How many occurrences have already been recorded (or skipped).
  final int generated;
  final bool active;

  DateTime occurrence(int n) => switch (frequency) {
        Frequency.weekly => DateTime(start.year, start.month, start.day + 7 * n),
        Frequency.monthly => addMonths(start, n),
        Frequency.yearly => addMonths(start, 12 * n),
      };

  DateTime get next => occurrence(generated);

  /// Skips the occurrences before [day] without recording them.
  Recurring skipBefore(DateTime day) {
    var n = generated;
    while (occurrence(n).isBefore(day)) {
      n++;
    }
    return copyWith(generated: n);
  }

  Recurring copyWith({int? generated, bool? active, String? categoryId}) =>
      Recurring(
        id: id,
        description: description,
        amountCents: amountCents,
        categoryId: categoryId ?? this.categoryId,
        method: method,
        frequency: frequency,
        start: start,
        generated: generated ?? this.generated,
        active: active ?? this.active,
      );

  Map<String, Object?> toMap() => {
        'id': id,
        'description': description,
        'amountCents': amountCents,
        'categoryId': categoryId,
        'method': method.name,
        'frequency': frequency.name,
        'start': isoDay(start),
        'generated': generated,
        'active': active ? 1 : 0,
      };

  factory Recurring.fromMap(Map<String, Object?> m) => Recurring(
        id: m['id'] as String,
        description: m['description'] as String? ?? '',
        amountCents: m['amountCents'] as int,
        categoryId: m['categoryId'] as String,
        method: PaymentMethod.parse(m['method'] as String?),
        frequency: Frequency.parse(m['frequency'] as String),
        start: parseIsoDay(m['start'] as String),
        generated: m['generated'] as int? ?? 0,
        active: (m['active'] as int? ?? 1) == 1,
      );
}

/// Fallback category: it cannot be deleted.
const otherCategoryId = 'other';

/// Names of the built-in categories: English, then Italian.
const defaultCategoryNames = {
  'groceries': ['Groceries', 'Alimentari'],
  'home': ['Home and bills', 'Casa e bollette'],
  'dining': ['Bars and restaurants', 'Bar e ristoranti'],
  'transport': ['Transport', 'Trasporti'],
  'health': ['Health', 'Salute'],
  'leisure': ['Leisure', 'Svago'],
  'shopping': ['Shopping', 'Shopping'],
  'travel': ['Travel', 'Viaggi'],
  'subscriptions': ['Subscriptions', 'Abbonamenti'],
  otherCategoryId: ['Other', 'Altro'],
};

const defaultCategories = [
  Category(id: 'groceries', name: '', icon: 'cart', colorSlot: 5, position: 0),
  Category(id: 'home', name: '', icon: 'home', colorSlot: 0, position: 1),
  Category(id: 'dining', name: '', icon: 'food', colorSlot: 1, position: 2),
  Category(id: 'transport', name: '', icon: 'car', colorSlot: 2, position: 3),
  Category(id: 'health', name: '', icon: 'health', colorSlot: 7, position: 4),
  Category(id: 'leisure', name: '', icon: 'movie', colorSlot: 6, position: 5),
  Category(id: 'shopping', name: '', icon: 'bag', colorSlot: 4, position: 6),
  Category(id: 'travel', name: '', icon: 'flight', colorSlot: 3, position: 7),
  Category(id: 'subscriptions', name: '', icon: 'subs', colorSlot: 6, position: 8),
  Category(id: otherCategoryId, name: '', icon: 'other', colorSlot: 0, position: 9),
];
