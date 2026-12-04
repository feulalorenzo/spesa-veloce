import 'package:material_ui/material_ui.dart';

import '../format.dart';
import '../l10n.dart';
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
    final s = S.of(context);
    final store = StoreScope.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(s.recurringTitle)),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _open(context),
        icon: const Icon(Icons.add),
        label: Text(s.addRecurring),
      ),
      body: store.recurring.isEmpty
          ? EmptyState(icon: Icons.event_repeat, text: s.recurringEmpty)
          : ListView(
              padding: const EdgeInsets.only(bottom: 96),
              children: [
                for (final r in store.recurring)
                  ListTile(
                    leading: CategoryAvatar(store.category(r.categoryId)),
                    title: Text(r.description.isEmpty
                        ? s.categoryName(store.category(r.categoryId))
                        : r.description),
                    subtitle:
                        Text(r.active ? s.nextDue(r.frequency, r.next) : s.paused(r.frequency)),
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
  late PaymentMethod _method = _old?.method ?? PaymentMethod.card;
  late Frequency _freq = _old?.frequency ?? Frequency.monthly;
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
    final s = S.of(context);
    final cents = parseAmount(_amount.text);
    if (cents == null || _category == null) {
      toast(context, cents == null ? s.invalidAmount : s.chooseCategory);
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
    final s = S.of(context);
    final store = StoreScope.of(context);
    final old = _old;
    return Scaffold(
      appBar: AppBar(
        title: Text(old == null ? s.newRecurring : s.editRecurring),
        actions: [
          if (old != null)
            IconButton(
              tooltip: s.delete,
              icon: const Icon(Icons.delete_outline),
              onPressed: () async {
                final nav = Navigator.of(context);
                final ok = await confirm(
                    context, s.deleteRecurringTitle, s.deleteRecurringText, s.delete);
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
            decoration: InputDecoration(labelText: s.description, hintText: s.descriptionHint),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _amount,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(labelText: s.amount, suffixText: '€'),
          ),
          const SizedBox(height: 16),
          CategoryPicker(selected: _category, onSelected: (c) => setState(() => _category = c)),
          const SizedBox(height: 16),
          Wrap(spacing: 8, children: [
            for (final f in Frequency.values)
              ChoiceChip(
                label: Text(s.frequency(f)),
                selected: _freq == f,
                onSelected: (_) => setState(() => _freq = f),
              ),
          ]),
          const SizedBox(height: 16),
          DateField(
            label: s.firstDue,
            date: _start,
            onChanged: (d) => setState(() => _start = d),
          ),
          if (old == null && _start.isBefore(store.today))
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(s.pastDueNote),
            ),
          const SizedBox(height: 16),
          MethodPicker(selected: _method, onSelected: (m) => setState(() => _method = m)),
          const SizedBox(height: 8),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(s.active),
            value: _active,
            onChanged: (x) => setState(() => _active = x),
          ),
          const SizedBox(height: 8),
          FilledButton(
            onPressed: _save,
            child: Padding(padding: const EdgeInsets.all(12), child: Text(s.save)),
          ),
        ],
      ),
    );
  }
}
