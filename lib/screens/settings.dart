import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../backup.dart';
import '../format.dart';
import '../store.dart';
import '../widgets.dart';
import 'categories.dart';
import 'recurring.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  Future<void> _budget(BuildContext context) async {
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
      if (context.mounted) toast(context, 'Importo non valido');
      return;
    }
    await store.setSetting('monthlyBudget', '$cents');
  }

  Future<void> _export(BuildContext context, {required bool csv}) async {
    final store = StoreScope.read(context);
    final content = csv
        ? expensesToCsv(store.expenses, (id) => store.category(id).name)
        : store.backup().toJson();
    try {
      final saved = await FilePicker.saveFile(
        fileName: 'spesa-veloce-${isoDay(store.today)}.${csv ? 'csv' : 'json'}',
        bytes: utf8.encode(content),
        mimeType: csv ? 'text/csv' : 'application/json',
      );
      if (saved == null) return;
      if (!csv) await store.setSetting('lastBackup', isoDay(store.today));
      if (context.mounted) toast(context, 'File salvato');
    } catch (e) {
      if (context.mounted) toast(context, 'Esportazione non riuscita: $e');
    }
  }

  Future<void> _import(BuildContext context) async {
    final store = StoreScope.read(context);
    try {
      final file = await FilePicker.pickFile();
      if (file == null) return;
      final text = utf8.decode(await file.readAsBytes());
      if (!context.mounted) return;
      if (text.replaceFirst('﻿', '').trimLeft().startsWith('{')) {
        await _importBackup(context, store, Backup.fromJson(text.replaceFirst('﻿', '')));
      } else {
        await _importCsv(context, store, parseCsv(text));
      }
    } on FormatException catch (e) {
      if (context.mounted) {
        toast(context,
            e.source == null ? e.message : 'Il file non è leggibile: serve un JSON o CSV in UTF-8.');
      }
    } catch (e) {
      if (context.mounted) toast(context, 'Importazione non riuscita: $e');
    }
  }

  Future<void> _importBackup(BuildContext context, Store store, Backup b) async {
    final replace = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Importa backup'),
        content: Text('Il file contiene ${b.expenses.length} spese.\n\n'
            'Unisci: aggiunge solo ciò che manca.\n'
            'Sostituisci: cancella i dati attuali (${store.expenses.length} spese) '
            'e carica quelli del file.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c), child: const Text('Annulla')),
          TextButton(onPressed: () => Navigator.pop(c, true), child: const Text('Sostituisci')),
          FilledButton(onPressed: () => Navigator.pop(c, false), child: const Text('Unisci')),
        ],
      ),
    );
    if (replace == null) return;
    if (replace) {
      await store.replaceWith(b);
      if (context.mounted) toast(context, 'Dati ripristinati: ${b.expenses.length} spese');
    } else {
      final n = await store.mergeWith(b);
      if (context.mounted) toast(context, '$n spese aggiunte');
    }
  }

  Future<void> _importCsv(BuildContext context, Store store, CsvResult r) async {
    final bad = r.badLines;
    final ok = await confirm(
      context,
      'Importa CSV',
      'Trovate ${r.rows.length} spese. Quelle già presenti non verranno duplicate.'
          '${bad.isEmpty ? '' : '\n\n${bad.length} righe non valide saranno ignorate (${bad.take(8).join(', ')}${bad.length > 8 ? '…' : ''}).'}',
      'Importa',
    );
    if (!ok) return;
    final n = await store.importCsv(r.rows);
    if (context.mounted) toast(context, '$n spese aggiunte');
  }

  Future<void> _wipe(BuildContext context) async {
    final store = StoreScope.read(context);
    final ok = await confirm(
        context,
        'Cancellare tutti i dati?',
        'Verranno eliminate ${store.expenses.length} spese, le ricorrenze, le categorie '
            'personali e i budget. Non si può annullare: esporta prima un backup.',
        'Cancella tutto');
    if (!ok) return;
    await store.wipe();
    if (context.mounted) toast(context, 'Dati cancellati');
  }

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    void push(Widget w) =>
        Navigator.push(context, MaterialPageRoute<void>(builder: (_) => w));
    Widget header(String s) => Padding(
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 4),
          child: Text(s, style: Theme.of(context).textTheme.labelLarge),
        );
    final budget = store.monthlyBudget;
    final last = store.lastBackup;
    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          header('Pianificazione'),
          ListTile(
            leading: const Icon(Icons.savings_outlined),
            title: const Text('Budget mensile'),
            subtitle: Text(budget == null ? 'Non impostato' : euro(budget)),
            onTap: () => _budget(context),
          ),
          ListTile(
            leading: const Icon(Icons.category_outlined),
            title: const Text('Categorie e budget'),
            subtitle: Text('${store.categories.length} categorie'),
            onTap: () => push(const CategoriesScreen()),
          ),
          ListTile(
            leading: const Icon(Icons.event_repeat),
            title: const Text('Spese ricorrenti'),
            subtitle: Text('${store.recurring.where((r) => r.active).length} attive'),
            onTap: () => push(const RecurringScreen()),
          ),
          header('I tuoi dati'),
          ListTile(
            leading: const Icon(Icons.save_alt),
            title: const Text('Esporta backup completo'),
            subtitle: Text(last == null
                ? 'File JSON con tutti i dati'
                : 'Ultimo backup: ${dayLong(last)}'),
            onTap: () => _export(context, csv: false),
          ),
          ListTile(
            leading: const Icon(Icons.table_chart_outlined),
            title: const Text('Esporta spese in CSV'),
            subtitle: const Text('Per Excel o Fogli Google'),
            onTap: () => _export(context, csv: true),
          ),
          ListTile(
            leading: const Icon(Icons.file_open_outlined),
            title: const Text('Importa'),
            subtitle: const Text('Backup JSON oppure CSV'),
            onTap: () => _import(context),
          ),
          ListTile(
            leading: const Icon(Icons.delete_forever_outlined),
            title: const Text('Cancella tutti i dati'),
            onTap: () => _wipe(context),
          ),
          header('Aspetto'),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: SegmentedButton<String>(
              segments: const [
                ButtonSegment(value: 'system', label: Text('Sistema')),
                ButtonSegment(value: 'light', label: Text('Chiaro')),
                ButtonSegment(value: 'dark', label: Text('Scuro')),
              ],
              selected: {store.themeMode},
              onSelectionChanged: (s) => store.setSetting('themeMode', s.first),
            ),
          ),
          const Padding(
            padding: EdgeInsets.all(16),
            child: Text('I dati restano solo su questo telefono: disinstallando '
                "l'app si perdono, quindi esporta ogni tanto un backup."),
          ),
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
  Widget build(BuildContext context) => AlertDialog(
        title: const Text('Budget mensile'),
        content: TextField(
          controller: _c,
          autofocus: true,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: const InputDecoration(
              suffixText: '€', helperText: 'Lascia vuoto per toglierlo'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Annulla')),
          FilledButton(
              onPressed: () => Navigator.pop(context, _c.text), child: const Text('Salva')),
        ],
      );
}
