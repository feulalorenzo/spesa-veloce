import 'dart:convert';

import 'format.dart';
import 'legacy.dart';
import 'models.dart';

/// Why an import was refused. The screen turns it into a translated message.
enum ImportError { notBackup, newerVersion, corrupt, empty, missingColumns, unreadable }

class ImportException implements Exception {
  const ImportException(this.error);
  final ImportError error;

  @override
  String toString() => 'ImportException(${error.name})';
}

class Backup {
  const Backup({
    required this.categories,
    required this.expenses,
    required this.recurring,
    required this.settings,
  });

  final List<Category> categories;
  final List<Expense> expenses;
  final List<Recurring> recurring;
  final Map<String, String> settings;

  /// 1: version 1.0, Italian identifiers. 2: English identifiers.
  static const formatVersion = 2;

  String toJson() => const JsonEncoder.withIndent(' ').convert({
        'app': 'spesa_veloce',
        'version': formatVersion,
        'categories': [for (final c in categories) c.toMap()],
        'expenses': [for (final e in expenses) e.toMap()],
        'recurring': [for (final r in recurring) r.toMap()],
        'settings': settings,
      });

  /// Validates everything before returning: a broken file never touches the data.
  factory Backup.fromJson(String source) {
    try {
      final m = jsonDecode(source) as Map<String, dynamic>;
      if (m['app'] != 'spesa_veloce') throw const ImportException(ImportError.notBackup);
      final version = m['version'] as int;
      if (version > formatVersion) throw const ImportException(ImportError.newerVersion);
      final legacy = version < 2;
      List<T> list<T>(String k, T Function(Map<String, Object?>) f,
              Map<String, Object?> Function(Map<String, Object?>) migrate) =>
          [
            for (final x in (m[k] as List? ?? const []))
              f(legacy
                  ? migrate((x as Map).cast<String, Object?>())
                  : (x as Map).cast<String, Object?>()),
          ];
      return Backup(
        categories: list('categories', Category.fromMap, migrateCategory),
        expenses: list('expenses', Expense.fromMap, migrateExpense),
        recurring: list('recurring', Recurring.fromMap, migrateRecurring),
        settings: {
          for (final e in ((m['settings'] as Map?) ?? const {}).entries)
            e.key as String: e.value as String,
        },
      );
    } on ImportException {
      rethrow;
    } on FormatException {
      throw const ImportException(ImportError.corrupt);
    } on Error {
      throw const ImportException(ImportError.corrupt);
    }
  }
}

class CsvRow {
  const CsvRow(this.date, this.amountCents, this.category, this.description, this.method);
  final DateTime date;
  final int amountCents;
  final String category;
  final String description;
  final PaymentMethod method;
}

class CsvResult {
  const CsvResult(this.rows, this.badLines);
  final List<CsvRow> rows;

  /// Line numbers that were skipped.
  final List<int> badLines;
}

/// Column headers and labels of the exported CSV, in the app language.
class CsvLabels {
  const CsvLabels(this.headers, this.categoryName, this.methodName);
  final List<String> headers;
  final String Function(String categoryId) categoryName;
  final String Function(PaymentMethod) methodName;
}

/// Uses ; as separator when the decimal separator is a comma, so the file
/// opens directly in a spreadsheet set to the same language.
String expensesToCsv(Iterable<Expense> expenses, CsvLabels labels) {
  final sep = decimalSeparator == ',' ? ';' : ',';
  String q(String s) => RegExp('[;,"\r\n]').hasMatch(s) ? '"${s.replaceAll('"', '""')}"' : s;
  final b = StringBuffer('﻿${labels.headers.join(sep)}\r\n');
  for (final e in expenses) {
    b.write([
      isoDay(e.date),
      q(amountInput(e.amountCents)),
      q(labels.categoryName(e.categoryId)),
      q(e.description),
      q(labels.methodName(e.method)),
    ].join(sep));
    b.write('\r\n');
  }
  return b.toString();
}

/// Reads column names in English or Italian.
CsvResult parseCsv(String source) {
  final text = source.startsWith('﻿') ? source.substring(1) : source;
  final firstLine = text.split('\n').first;
  final sep = [';', '\t', ','].firstWhere(firstLine.contains, orElse: () => ';');
  final table = _cells(text, sep);
  if (table.isEmpty) throw const ImportException(ImportError.empty);
  final head = [for (final c in table.first) c.trim().toLowerCase()];
  int col(List<String> names) => head.indexWhere(names.contains);
  final iDate = col(['date', 'data']);
  final iAmount = col(['amount', 'importo', 'spesa']);
  if (iDate < 0 || iAmount < 0) throw const ImportException(ImportError.missingColumns);
  final iCat = col(['category', 'categoria']);
  final iDesc = col(['description', 'descrizione', 'note', 'notes']);
  final iMethod = col(['method', 'metodo']);
  final rows = <CsvRow>[];
  final bad = <int>[];
  for (var i = 1; i < table.length; i++) {
    final r = table[i];
    if (r.every((c) => c.trim().isEmpty)) continue;
    String at(int k) => k >= 0 && k < r.length ? r[k].trim() : '';
    final amount = parseAmount(at(iAmount));
    try {
      final date = parseAnyDay(at(iDate));
      if (amount == null) throw const FormatException();
      rows.add(CsvRow(date, amount, at(iCat), at(iDesc), PaymentMethod.parse(at(iMethod))));
    } on FormatException {
      bad.add(i + 1);
    }
  }
  return CsvResult(rows, bad);
}

List<List<String>> _cells(String s, String sep) {
  final out = <List<String>>[];
  var row = <String>[];
  final cell = StringBuffer();
  var quoted = false;
  void endCell() {
    row.add(cell.toString());
    cell.clear();
  }

  for (var i = 0; i < s.length; i++) {
    final c = s[i];
    if (quoted) {
      if (c != '"') {
        cell.write(c);
      } else if (i + 1 < s.length && s[i + 1] == '"') {
        cell.write('"');
        i++;
      } else {
        quoted = false;
      }
    } else if (c == '"' && cell.isEmpty) {
      quoted = true;
    } else if (c == sep) {
      endCell();
    } else if (c == '\n') {
      endCell();
      out.add(row);
      row = [];
    } else if (c != '\r') {
      cell.write(c);
    }
  }
  if (cell.isNotEmpty || row.isNotEmpty) {
    endCell();
    out.add(row);
  }
  return out;
}
