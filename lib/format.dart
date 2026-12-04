import 'package:intl/intl.dart';

// Every formatter follows Intl.defaultLocale, which the localizations
// delegate sets to the app language.

String euro(int cents) => NumberFormat.currency(symbol: '€').format(cents / 100);

/// Short form without cents, for axes and labels.
String euroShort(num cents) {
  final v = cents / 100;
  if (v.abs() >= 10000) return NumberFormat.compactCurrency(symbol: '€').format(v);
  return NumberFormat.currency(symbol: '€', decimalDigits: 0).format(v);
}

/// Editable amount, e.g. 1234,50 in Italian or 1234.50 in English.
String amountInput(int cents) => NumberFormat('0.00').format(cents / 100);

/// The decimal separator of the app language.
String get decimalSeparator => NumberFormat('0.00').symbols.DECIMAL_SEP;

String _cap(String s) => s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);

String monthYear(DateTime d) => _cap(DateFormat.yMMMM().format(d));
String monthName(int m) => _cap(DateFormat.MMMM().format(DateTime(2024, m)));
String monthShort(int m) => DateFormat.MMM().format(DateTime(2024, m));
String weekdayName(int weekday) => _cap(DateFormat.EEEE().format(DateTime(2024, 1, weekday)));
String weekdayShort(int weekday) => _cap(DateFormat.E().format(DateTime(2024, 1, weekday)));
String dayLong(DateTime d) => DateFormat.yMMMMd().format(d);
String dayShort(DateTime d) => DateFormat.MMMd().format(d);

/// Day heading: [todayLabel], [yesterdayLabel] or the full date.
String dayHeader(DateTime d, DateTime today, String todayLabel, String yesterdayLabel) {
  if (d == today) return todayLabel;
  if (d == DateTime(today.year, today.month, today.day - 1)) return yesterdayLabel;
  return _cap((d.year == today.year ? DateFormat.MMMMEEEEd() : DateFormat.yMMMMEEEEd())
      .format(d));
}

String isoDay(DateTime d) => '${d.year.toString().padLeft(4, '0')}-'
    '${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

/// Also rejects impossible dates (2024-02-31).
DateTime parseIsoDay(String s) {
  final m = RegExp(r'^(\d{4})-(\d{1,2})-(\d{1,2})').firstMatch(s.trim());
  if (m == null) throw FormatException('Invalid date: $s');
  return _strict(int.parse(m[1]!), int.parse(m[2]!), int.parse(m[3]!), s);
}

/// Accepts 2024-03-05, 05/03/2024 and 5-3-24 (day before month).
DateTime parseAnyDay(String s) {
  final t = s.trim();
  if (RegExp(r'^\d{4}-').hasMatch(t)) return parseIsoDay(t);
  final m = RegExp(r'^(\d{1,2})[/.\-](\d{1,2})[/.\-](\d{4}|\d{2})$').firstMatch(t);
  if (m == null) throw FormatException('Invalid date: $s');
  var y = int.parse(m[3]!);
  if (y < 100) y += 2000;
  return _strict(y, int.parse(m[2]!), int.parse(m[1]!), s);
}

DateTime _strict(int y, int m, int d, String src) {
  final r = DateTime(y, m, d);
  if (r.year != y || r.month != m || r.day != d) {
    throw FormatException('Invalid date: $src');
  }
  return r;
}

DateTime dayOnly(DateTime d) => DateTime(d.year, d.month, d.day);
int daysInMonth(int y, int m) => DateTime(y, m + 1, 0).day;

/// Adds months, clamping the day to the end of the month.
DateTime addMonths(DateTime d, int n) {
  final first = DateTime(d.year, d.month + n, 1);
  final last = daysInMonth(first.year, first.month);
  return DateTime(first.year, first.month, d.day > last ? last : d.day);
}

/// Reads an amount in cents: "12,5" "1.234,56" "12.50" "1,234.56" "€ 8".
/// Returns null unless it is a plausible positive number.
int? parseAmount(String input) {
  final s = input.replaceAll(RegExp(r'[€\s ]'), '');
  if (!RegExp(r'^\d[\d.,]*$').hasMatch(s)) return null;
  final sep = s.lastIndexOf(RegExp(r'[.,]'));
  var whole = s;
  var frac = '';
  if (sep >= 0) {
    final tail = s.substring(sep + 1);
    final repeated = s[sep].allMatches(s).length > 1;
    // Three digits after a single separator (1.234), or a repeated separator
    // (1.234.567), mean thousands.
    final thousands = repeated || (tail.length == 3 && sep <= 3);
    if (!thousands) {
      if (tail.length > 2) return null;
      whole = s.substring(0, sep);
      frac = tail;
    }
  }
  final w = whole.replaceAll(RegExp(r'[.,]'), '');
  if (w.length > 9) return null;
  final cents = int.parse(w) * 100 + int.parse(frac.padRight(2, '0'));
  return cents > 0 ? cents : null;
}
