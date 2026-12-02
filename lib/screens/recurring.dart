import 'package:material_ui/material_ui.dart';

import '../format.dart';
import '../models.dart';
import '../store.dart';
import '../widgets.dart';
import 'expense_form.dart';

class RecurringScreen extends StatelessWidget {
  const RecurringScreen({super.key});

  void _open(BuildContext context, [Recurring? r]) => Navigator.push(
      context, MaterialPageRoute<void>(builder: (_) => RecurringForm(recurring: r)));

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Spese ricorrenti')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _open(context),
        icon: const Icon(Icons.add),
        label: const Text('Ricorrenza'),
      ),
      body: store.recurring.isEmpty
          ? const EmptyState(
              icon: Icons.event_repeat,
              text: 'Affitto, abbonamenti, bollette: aggiungili qui e verranno '
                  'registrati da soli alla scadenza.')
          : ListView(
              padding: const EdgeInsets.only(bottom: 96),
              children: [
                for (final r in store.recurring)
                  ListTile(
                    leading: CategoryAvatar(store.category(r.categoryId)),
                    title: Text(
                        r.description.isEmpty ? store.category(r.categoryId).name : r.description),
                    subtitle: Text(r.active
                        ? '${r.frequency.label} · prossima ${dayLong(r.next)}'
                        : '${r.frequency.label} · in pausa'),
                    trailing: Text(euro(r.amountCents),
                        style: Theme.of(context).textTheme.titleSmall),
                    onTap: () => _open(context, r),
                  ),
              ],
            ),
    );
  }
}

class RecurringForm extends StatefulWidget {
  const RecurringForm({super.key, this.recurring});
  final Recurring? recurring;

  @override
  State<RecurringForm> createState() => _RecurringFormState();
}

class _RecurringFormState extends State<RecurringForm> {
  late final Recurring? _old = widget.recurring;
  late final _amount =
      TextEditingController(text: _old == null ? '' : amountInput(_old.amountCents));
  late final _desc = TextEditingController(text: _old?.description ?? '');
  late String? _category = _old?.categoryId;
  late PaymentMethod _method = _old?.method ?? PaymentMethod.carta;
  late Frequency _freq = _old?.frequency ?? Frequency.mensile;
  late DateTime _start = _old?.start ?? StoreScope.read(context).today;
  late bool _active = _old?.active ?? true;
  bool _saving = false;

  @override
  void dispose() {
    _amount.dispose();
    _desc.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving) return;
    final cents = parseAmount(_amount.text);
    if (cents == null || _category == null) {
      toast(context, cents == null ? 'Inserisci un importo valido' : 'Scegli una categoria');
      return;
    }
    _saving = true;
    await StoreScope.read(context).saveRecurring(Recurring(
      id: _old?.id ?? newId(),
      description: _desc.text.trim(),
      amountCents: cents,
      categoryId: _category!,
      method: _method,
      frequency: _freq,
      start: _start,
      generated: _old?.generated ?? 0,
      active: _active,
    ));
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final old = _old;
    return Scaffold(
      appBar: AppBar(
        title: Text(old == null ? 'Nuova ricorrenza' : 'Modifica ricorrenza'),
        actions: [
          if (old != null)
            IconButton(
              tooltip: 'Elimina',
              icon: const Icon(Icons.delete_outline),
              onPressed: () async {
                final nav = Navigator.of(context);
                final ok = await confirm(context, 'Eliminare la ricorrenza?',
                    'Le spese già registrate restano nei movimenti.', 'Elimina');
                if (!ok) return;
                await store.deleteRecurring(old.id);
                nav.pop();
              },
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            controller: _desc,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(labelText: 'Descrizione', hintText: 'Affitto'),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _amount,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(labelText: 'Importo', suffixText: '€'),
          ),
          const SizedBox(height: 16),
          CategoryPicker(selected: _category, onSelected: (c) => setState(() => _category = c)),
          const SizedBox(height: 16),
          Wrap(spacing: 8, children: [
            for (final f in Frequency.values)
              ChoiceChip(
                label: Text(f.label),
                selected: _freq == f,
                onSelected: (_) => setState(() => _freq = f),
              ),
          ]),
          const SizedBox(height: 16),
          DateField(
            label: 'Prima scadenza',
            date: _start,
            onChanged: (d) => setState(() => _start = d),
          ),
          if (old == null && _start.isBefore(store.today))
            const Padding(
              padding: EdgeInsets.only(top: 8),
              child: Text('Le scadenze passate verranno registrate subito nei movimenti.'),
            ),
          const SizedBox(height: 16),
          MethodPicker(selected: _method, onSelected: (m) => setState(() => _method = m)),
          const SizedBox(height: 8),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Attiva'),
            value: _active,
            onChanged: (x) => setState(() => _active = x),
          ),
          const SizedBox(height: 8),
          FilledButton(
            onPressed: _save,
            child: const Padding(padding: EdgeInsets.all(12), child: Text('Salva')),
          ),
        ],
      ),
    );
  }
}
