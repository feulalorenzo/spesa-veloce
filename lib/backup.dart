import 'dart:convert';

import 'format.dart';
import 'models.dart';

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

  String toJson() => const JsonEncoder.withIndent(' ').convert({
        'app': 'spesa_veloce',
        'version': 1,
        'categories': [for (final c in categories) c.toMap()],
        'expenses': [for (final e in expenses) e.toMap()],
        'recurring': [for (final r in recurring) r.toMap()],
        'settings': settings,
      });

  /// Valida tutto prima di restituire: un file rotto non tocca i dati.
  factory Backup.fromJson(String source) {
    try {
      final m = jsonDecode(source) as Map<String, dynamic>;
      if (m['app'] != 'spesa_veloce') {
        throw const FormatException('Il file non è un backup di Spesa Veloce.');
      }
      if ((m['version'] as int) > 1) {
        throw const FormatException(
            "Backup creato da una versione più recente dell'app.");
      }
      List<T> list<T>(String k, T Function(Map<String, Object?>) f) => [
            for (final x in (m[k] as List? ?? const []))
              f((x as Map).cast<String, Object?>()),
          ];
      return Backup(
        categories: list('categories', Category.fromMap),
        expenses: list('expenses', Expense.fromMap),
        recurring: list('recurring', Recurring.fromMap),
        settings: {
          for (final e in ((m['settings'] as Map?) ?? const {}).entries)
            e.key as String: e.value as String,
        },
      );
    } on FormatException {
      rethrow;
    } on Error {
      throw const FormatException('Il backup è danneggiato o incompleto.');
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

  /// Numeri di riga scartati.
  final List<int> badLines;
}

/// CSV con ; e virgola decimale: si apre direttamente in Excel italiano.
String expensesToCsv(Iterable<Expense> expenses, String Function(String id) categoryName) {
  String q(String s) =>
      RegExp('[;"\r\n]').hasMatch(s) ? '"${s.replaceAll('"', '""')}"' : s;
  final b = StringBuffer('﻿Data;Importo;Categoria;Descrizione;Metodo\r\n');
  for (final e in expenses) {
    b.write([
      isoDay(e.date),
      amountInput(e.amountCents),
      q(categoryName(e.categoryId)),
      q(e.description),
      q(e.method.label),
    ].join(';'));
    b.write('\r\n');
  }
  return b.toString();
}

CsvResult parseCsv(String source) {
  final text = source.startsWith('﻿') ? source.substring(1) : source;
  final firstLine = text.split('\n').first;
  final sep = [';', '\t', ','].firstWhere(firstLine.contains, orElse: () => ';');
  final table = _cells(text, sep);
  if (table.isEmpty) throw const FormatException('Il file è vuoto.');
  final head = [for (final c in table.first) c.trim().toLowerCase()];
  int col(List<String> names) => head.indexWhere(names.contains);
  final iDate = col(['data', 'date']);
  final iAmount = col(['importo', 'amount', 'spesa']);
  if (iDate < 0 || iAmount < 0) {
    throw const FormatException('Servono almeno le colonne "Data" e "Importo".');
  }
  final iCat = col(['categoria', 'category']);
  final iDesc = col(['descrizione', 'description', 'note']);
  final iMethod = col(['metodo', 'method']);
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
      rows.add(CsvRow(
          date, amount, at(iCat), at(iDesc), PaymentMethod.parse(at(iMethod))));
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
