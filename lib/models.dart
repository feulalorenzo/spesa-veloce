import 'format.dart';

/// Una categoria di spesa. [colorSlot] indicizza la palette in theme.dart.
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
  final String name;
  final String icon;
  final int colorSlot;

  /// Budget mensile facoltativo.
  final int? budgetCents;
  final int position;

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
    this.method = PaymentMethod.carta,
    this.recurringId,
  });

  final String id;
  final int amountCents;
  final String categoryId;

  /// Solo giorno, senza orario.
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
  carta('Carta'),
  contanti('Contanti'),
  bonifico('Bonifico'),
  app('App / online');

  const PaymentMethod(this.label);
  final String label;

  static PaymentMethod parse(String? s) {
    final v = (s ?? '').trim().toLowerCase();
    return values.firstWhere(
      (m) => m.name == v || m.label.toLowerCase() == v,
      orElse: () => carta,
    );
  }
}

enum Frequency {
  settimanale('Ogni settimana'),
  mensile('Ogni mese'),
  annuale('Ogni anno');

  const Frequency(this.label);
  final String label;
}

/// Spesa ricorrente. L'occorrenza n-esima è calcolata sempre da [start],
/// così un affitto del 31 torna al 31 dopo febbraio.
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

  /// Quante occorrenze sono già state registrate (o saltate).
  final int generated;
  final bool active;

  DateTime occurrence(int n) => switch (frequency) {
        Frequency.settimanale =>
          DateTime(start.year, start.month, start.day + 7 * n),
        Frequency.mensile => addMonths(start, n),
        Frequency.annuale => addMonths(start, 12 * n),
      };

  DateTime get next => occurrence(generated);

  /// Salta le occorrenze prima di [day] (escluso) senza registrarle.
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
        frequency: Frequency.values.byName(m['frequency'] as String),
        start: parseIsoDay(m['start'] as String),
        generated: m['generated'] as int? ?? 0,
        active: (m['active'] as int? ?? 1) == 1,
      );
}

/// Categoria di ripiego: non eliminabile.
const otherCategoryId = 'altro';

const defaultCategories = [
  Category(id: 'alimentari', name: 'Alimentari', icon: 'cart', colorSlot: 5, position: 0),
  Category(id: 'casa', name: 'Casa e bollette', icon: 'home', colorSlot: 0, position: 1),
  Category(id: 'ristoranti', name: 'Bar e ristoranti', icon: 'food', colorSlot: 1, position: 2),
  Category(id: 'trasporti', name: 'Trasporti', icon: 'car', colorSlot: 2, position: 3),
  Category(id: 'salute', name: 'Salute', icon: 'health', colorSlot: 7, position: 4),
  Category(id: 'svago', name: 'Svago', icon: 'movie', colorSlot: 6, position: 5),
  Category(id: 'shopping', name: 'Shopping', icon: 'bag', colorSlot: 4, position: 6),
  Category(id: 'viaggi', name: 'Viaggi', icon: 'flight', colorSlot: 3, position: 7),
  Category(id: 'abbonamenti', name: 'Abbonamenti', icon: 'subs', colorSlot: 6, position: 8),
  Category(id: otherCategoryId, name: 'Altro', icon: 'other', colorSlot: 0, position: 9),
];
