import 'format.dart';
import 'models.dart';

int total(Iterable<Expense> es) => es.fold(0, (s, e) => s + e.amountCents);

Iterable<Expense> inMonth(Iterable<Expense> es, DateTime m) =>
    es.where((e) => e.date.year == m.year && e.date.month == m.month);

Iterable<Expense> inYear(Iterable<Expense> es, int y) =>
    es.where((e) => e.date.year == y);

/// Twelve totals, January first.
List<int> monthlyTotals(Iterable<Expense> es, int year) {
  final t = List.filled(12, 0);
  for (final e in inYear(es, year)) {
    t[e.date.month - 1] += e.amountCents;
  }
  return t;
}

/// Running total day by day, up to and including [untilDay].
List<int> cumulativeMonth(Iterable<Expense> es, DateTime month, int untilDay) {
  final t = List.filled(untilDay, 0);
  for (final e in inMonth(es, month)) {
    if (e.date.day <= untilDay) t[e.date.day - 1] += e.amountCents;
  }
  return _running(t);
}

List<int> cumulativeYear(Iterable<Expense> es, int year, int untilMonth) =>
    _running(monthlyTotals(es, year).sublist(0, untilMonth));

List<int> _running(List<int> t) {
  for (var i = 1; i < t.length; i++) {
    t[i] += t[i - 1];
  }
  return t;
}

/// Totals by key, largest first.
List<MapEntry<K, int>> totalsBy<K>(Iterable<Expense> es, K Function(Expense) key) {
  final m = <K, int>{};
  for (final e in es) {
    final k = key(e);
    m[k] = (m[k] ?? 0) + e.amountCents;
  }
  return m.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
}

/// Monday first.
List<int> weekdayTotals(Iterable<Expense> es) {
  final t = List.filled(7, 0);
  for (final e in es) {
    t[e.date.weekday - 1] += e.amountCents;
  }
  return t;
}

/// Average of the months elapsed, starting from the first with an expense.
int monthlyAverage(List<int> totals, int year, DateTime today) {
  final first = totals.indexWhere((t) => t > 0);
  if (first < 0) return 0;
  final last = year == today.year ? today.month : 12;
  if (last <= first) return 0;
  final sum = totals.sublist(first, last).fold(0, (a, b) => a + b);
  return (sum / (last - first)).round();
}

/// Month-end estimate: expenses already recorded, plus the daily pace of the
/// non-recurring ones over the remaining days, plus recurring ones still due.
int monthForecast(Iterable<Expense> es, Iterable<Recurring> rs, DateTime today) {
  final month = inMonth(es, today).toList();
  final variable =
      total(month.where((e) => e.recurringId == null && !e.date.isAfter(today)));
  final days = daysInMonth(today.year, today.month);
  final end = DateTime(today.year, today.month, days);
  var upcoming = 0;
  for (final r in rs.where((r) => r.active)) {
    for (var n = r.generated; !r.occurrence(n).isAfter(end); n++) {
      if (r.occurrence(n).isAfter(today)) upcoming += r.amountCents;
    }
  }
  return total(month) + (variable / today.day * (days - today.day)).round() + upcoming;
}
