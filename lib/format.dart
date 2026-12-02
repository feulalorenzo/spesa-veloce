import 'package:intl/intl.dart';

const _it = 'it_IT';

String euro(int cents) =>
    NumberFormat.currency(locale: _it, symbol: '€').format(cents / 100);

/// Versione corta senza centesimi, per assi ed etichette.
String euroShort(num cents) {
  final v = cents / 100;
  if (v.abs() >= 10000) {
    return '${NumberFormat('#,##0.#', _it).format(v / 1000)}k €';
  }
  return '${NumberFormat('#,##0', _it).format(v)} €';
}

/// Importo modificabile, es. 1234,50.
String amountInput(int cents) => NumberFormat('0.00', _it).format(cents / 100);

String _cap(String s) => s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);

String monthYear(DateTime d) => _cap(DateFormat('MMMM yyyy', _it).format(d));
String monthName(int m) => _cap(DateFormat('MMMM', _it).format(DateTime(2024, m)));
String monthShort(int m) => DateFormat('MMM', _it).format(DateTime(2024, m));
String dayLong(DateTime d) => DateFormat('d MMMM yyyy', _it).format(d);
String dayShort(DateTime d) => DateFormat('d MMM', _it).format(d);

/// Intestazione di giornata: Oggi, Ieri, o data estesa.
String dayHeader(DateTime d, DateTime today) {
  if (d == today) return 'Oggi';
  if (d == DateTime(today.year, today.month, today.day - 1)) return 'Ieri';
  final pattern = d.year == today.year ? 'EEEE d MMMM' : 'EEEE d MMMM yyyy';
  return _cap(DateFormat(pattern, _it).format(d));
}

String isoDay(DateTime d) => '${d.year.toString().padLeft(4, '0')}-'
    '${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

/// Rifiuta anche le date impossibili (2024-02-31).
DateTime parseIsoDay(String s) {
  final m = RegExp(r'^(\d{4})-(\d{1,2})-(\d{1,2})').firstMatch(s.trim());
  if (m == null) throw FormatException('Data non valida: $s');
  return _strict(int.parse(m[1]!), int.parse(m[2]!), int.parse(m[3]!), s);
}

/// Accetta 2024-03-05, 05/03/2024, 5-3-24.
DateTime parseAnyDay(String s) {
  final t = s.trim();
  if (RegExp(r'^\d{4}-').hasMatch(t)) return parseIsoDay(t);
  final m = RegExp(r'^(\d{1,2})[/.\-](\d{1,2})[/.\-](\d{4}|\d{2})$').firstMatch(t);
  if (m == null) throw FormatException('Data non valida: $s');
  var y = int.parse(m[3]!);
  if (y < 100) y += 2000;
  return _strict(y, int.parse(m[2]!), int.parse(m[1]!), s);
}

DateTime _strict(int y, int m, int d, String src) {
  final r = DateTime(y, m, d);
  if (r.year != y || r.month != m || r.day != d) {
    throw FormatException('Data non valida: $src');
  }
  return r;
}

DateTime dayOnly(DateTime d) => DateTime(d.year, d.month, d.day);
int daysInMonth(int y, int m) => DateTime(y, m + 1, 0).day;

/// Aggiunge mesi limitando il giorno alla fine del mese.
DateTime addMonths(DateTime d, int n) {
  final first = DateTime(d.year, d.month + n, 1);
  final last = daysInMonth(first.year, first.month);
  return DateTime(first.year, first.month, d.day > last ? last : d.day);
}

/// Legge un importo in centesimi: "12,5" "1.234,56" "12.50" "€ 8".
/// Restituisce null se non è un numero positivo plausibile.
int? parseAmount(String input) {
  final s = input.replaceAll(RegExp(r'[€\s ]'), '');
  if (!RegExp(r'^\d[\d.,]*$').hasMatch(s)) return null;
  final sep = s.lastIndexOf(RegExp(r'[.,]'));
  var whole = s;
  var frac = '';
  if (sep >= 0) {
    final tail = s.substring(sep + 1);
    final repeated = s[sep].allMatches(s).length > 1;
    // Tre cifre dopo un unico separatore (1.234), o separatore ripetuto
    // (1.234.567): sono migliaia.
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
