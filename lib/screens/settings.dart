import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../backup.dart';
import '../format.dart';
import '../l10n.dart';
import '../store.dart';
import '../widgets.dart';
import 'categories.dart';
import 'recurring.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  Future<void> _budget(BuildContext context) async {
    final s = S.of(context);
    final store = StoreScope.read(context);
    final text = await showDialog<String>(
      context: context,
      builder: (_) => _BudgetDialog(initial: store.monthlyBudget),
    );
    if (text == null) return;
    if (text.trim().isEmpty) {
      await store.setSetting('monthlyBudget', '');
      return;
    }
    final cents = parseAmount(text);
    if (cents == null) {
      if (context.mounted) toast(context, s.invalidAmountShort);
      return;
    }
    await store.setSetting('monthlyBudget', '$cents');
  }

  Future<void> _export(BuildContext context, {required bool csv}) async {
    final s = S.of(context);
    final store = StoreScope.read(context);
    final content = csv
        ? expensesToCsv(
            store.expenses,
            CsvLabels(s.csvHeaders, (id) => s.categoryName(store.category(id)), s.method),
          )
        : store.backup().toJson();
    try {
      final saved = await FilePicker.saveFile(
        fileName: 'spesa-veloce-${isoDay(store.today)}.${csv ? 'csv' : 'json'}',
        bytes: utf8.encode(content),
        mimeType: csv ? 'text/csv' : 'application/json',
      );
      if (saved == null) return;
      if (!csv) await store.setSetting('lastBackup', isoDay(store.today));
      if (context.mounted) toast(context, s.fileSaved);
    } catch (e) {
      if (context.mounted) toast(context, s.exportFailed(e));
    }
  }

  Future<void> _import(BuildContext context) async {
    final s = S.of(context);
    final store = StoreScope.read(context);
    try {
      final file = await FilePicker.pickFile();
      if (file == null) return;
      final String text;
      try {
        text = utf8.decode(await file.readAsBytes()).replaceFirst('﻿', '');
      } on FormatException {
        throw const ImportException(ImportError.unreadable);
      }
      if (!context.mounted) return;
      if (text.trimLeft().startsWith('{')) {
        await _importBackup(context, store, Backup.fromJson(text));
      } else {
        await _importCsv(context, store, parseCsv(text));
      }
    } on ImportException catch (e) {
      if (context.mounted) toast(context, s.importError(e.error));
    } catch (e) {
      if (context.mounted) toast(context, s.importFailed(e));
    }
  }

  Future<void> _importBackup(BuildContext context, Store store, Backup b) async {
    final s = S.of(context);
    final replace = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(s.importBackupTitle),
        content: Text(s.importBackupText(b.expenses.length, store.expenses.length)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c), child: Text(s.cancel)),
          TextButton(onPressed: () => Navigator.pop(c, true), child: Text(s.replace)),
          FilledButton(onPressed: () => Navigator.pop(c, false), child: Text(s.merge)),
        ],
      ),
    );
    if (replace == null) return;
    if (replace) {
      await store.replaceWith(b);
      if (context.mounted) toast(context, s.restored(b.expenses.length));
    } else {
      final n = await store.mergeWith(b);
      if (context.mounted) toast(context, s.added(n));
    }
  }

  Future<void> _importCsv(BuildContext context, Store store, CsvResult r) async {
    final s = S.of(context);
    final ok = await confirm(
        context, s.importCsvTitle, s.importCsvText(r.rows.length, r.badLines), s.import);
    if (!ok) return;
    final n = await store.importCsv(r.rows);
    if (context.mounted) toast(context, s.added(n));
  }

  Future<void> _wipe(BuildContext context) async {
    final s = S.of(context);
    final store = StoreScope.read(context);
    final ok =
        await confirm(context, s.wipeTitle, s.wipeText(store.expenses.length), s.wipeConfirm);
    if (!ok) return;
    await store.wipe();
    if (context.mounted) toast(context, s.wiped);
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final store = StoreScope.of(context);
    void push(Widget w) =>
        Navigator.push(context, MaterialPageRoute<void>(builder: (_) => w));
    Widget header(String text) => Padding(
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 4),
          child: Text(text, style: Theme.of(context).textTheme.labelLarge),
        );
    Widget choice(String key, String value, List<(String, String)> options) => Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          child: SegmentedButton<String>(
            segments: [for (final (v, label) in options) ButtonSegment(value: v, label: Text(label))],
            selected: {value},
            onSelectionChanged: (x) => store.setSetting(key, x.first),
          ),
        );
    final budget = store.monthlyBudget;
    final last = store.lastBackup;
    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          header(s.planning),
          ListTile(
            leading: const Icon(Icons.savings_outlined),
            title: Text(s.monthlyBudget),
            subtitle: Text(budget == null ? s.notSet : euro(budget)),
            onTap: () => _budget(context),
          ),
          ListTile(
            leading: const Icon(Icons.category_outlined),
            title: Text(s.categoriesTitle),
            subtitle: Text(s.categoriesCount(store.categories.length)),
            onTap: () => push(const CategoriesScreen()),
          ),
          ListTile(
            leading: const Icon(Icons.event_repeat),
            title: Text(s.recurringTitle),
            subtitle: Text(s.activeCount(store.recurring.where((r) => r.active).length)),
            onTap: () => push(const RecurringScreen()),
          ),
          header(s.yourData),
          ListTile(
            leading: const Icon(Icons.save_alt),
            title: Text(s.exportBackup),
            subtitle: Text(last == null ? s.exportBackupHint : s.lastBackup(last)),
            onTap: () => _export(context, csv: false),
          ),
          ListTile(
            leading: const Icon(Icons.table_chart_outlined),
            title: Text(s.exportCsv),
            subtitle: Text(s.exportCsvHint),
            onTap: () => _export(context, csv: true),
          ),
          ListTile(
            leading: const Icon(Icons.file_open_outlined),
            title: Text(s.import),
            subtitle: Text(s.importHint),
            onTap: () => _import(context),
          ),
          ListTile(
            leading: const Icon(Icons.delete_forever_outlined),
            title: Text(s.wipeAll),
            onTap: () => _wipe(context),
          ),
          header(s.appearance),
          choice('themeMode', store.themeMode, [
            ('system', s.themeSystem),
            ('light', s.themeLight),
            ('dark', s.themeDark),
          ]),
          header(s.language),
          // Language names stay in their own language.
          choice('language', store.language, [
            ('system', s.themeSystem),
            ('it', 'Italiano'),
            ('en', 'English'),
          ]),
          Padding(padding: const EdgeInsets.all(16), child: Text(s.localOnlyNote)),
        ],
      ),
    );
  }
}

class _BudgetDialog extends StatefulWidget {
  const _BudgetDialog({this.initial});
  final int? initial;

  @override
  State<_BudgetDialog> createState() => _BudgetDialogState();
}

class _BudgetDialogState extends State<_BudgetDialog> {
  late final _c = TextEditingController(
      text: widget.initial == null ? '' : amountInput(widget.initial!));

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    return AlertDialog(
      title: Text(s.monthlyBudget),
      content: TextField(
        controller: _c,
        autofocus: true,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        decoration: InputDecoration(suffixText: '€', helperText: s.budgetHelper),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(s.cancel)),
        FilledButton(onPressed: () => Navigator.pop(context, _c.text), child: Text(s.save)),
      ],
    );
  }
}
