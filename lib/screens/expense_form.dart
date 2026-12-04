import 'package:material_ui/material_ui.dart';

import '../format.dart';
import '../l10n.dart';
import '../models.dart';
import '../store.dart';
import '../theme.dart';
import '../widgets.dart';

Future<void> openExpenseForm(BuildContext context, {Expense? expense, Expense? template}) =>
    Navigator.push(
        context,
        MaterialPageRoute<void>(
            fullscreenDialog: true,
            builder: (_) => ExpenseForm(expense: expense, template: template)));

class ExpenseForm extends StatefulWidget {
  const ExpenseForm({super.key, this.expense, this.template});

  /// The expense to edit.
  final Expense? expense;

  /// The expense to copy the values from.
  final Expense? template;

  @override
  State<ExpenseForm> createState() => _ExpenseFormState();
}

class _ExpenseFormState extends State<ExpenseForm> {
  late final Expense? _src = widget.expense ?? widget.template;
  late final _amount =
      TextEditingController(text: _src == null ? '' : amountInput(_src.amountCents));
  late final _desc = TextEditingController(text: _src?.description ?? '');
  final _descFocus = FocusNode();
  late String? _category = _src?.categoryId;
  late PaymentMethod _method;
  late DateTime _date;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final store = StoreScope.read(context);
    _date = widget.expense?.date ?? store.today;
    // Suggest the last method used.
    _method = _src?.method ?? store.expenses.firstOrNull?.method ?? PaymentMethod.card;
  }

  @override
  void dispose() {
    _amount.dispose();
    _desc.dispose();
    _descFocus.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving) return;
    final s = S.of(context);
    final cents = parseAmount(_amount.text);
    final cat = _category;
    final error = cents == null
        ? s.invalidAmount
        : cat == null
            ? s.chooseCategory
            : null;
    if (error != null) {
      toast(context, error);
      return;
    }
    _saving = true;
    await StoreScope.read(context).saveExpense(Expense(
      id: widget.expense?.id ?? newId(),
      amountCents: cents!,
      categoryId: cat!,
      date: _date,
      description: _desc.text.trim(),
      method: _method,
      recurringId: widget.expense?.recurringId,
    ));
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final store = StoreScope.of(context);
    final t = Theme.of(context).textTheme;
    final editing = widget.expense;
    return Scaffold(
      appBar: AppBar(
        title: Text(editing == null ? s.newExpense : s.editExpense),
        actions: [
          if (editing != null) ...[
            IconButton(
              tooltip: s.duplicate,
              icon: const Icon(Icons.copy_outlined),
              onPressed: () => Navigator.pushReplacement(
                  context,
                  MaterialPageRoute<void>(
                      fullscreenDialog: true, builder: (_) => ExpenseForm(template: editing))),
            ),
            IconButton(
              tooltip: s.delete,
              icon: const Icon(Icons.delete_outline),
              onPressed: () async {
                final nav = Navigator.of(context);
                await deleteWithUndo(context, editing);
                nav.pop();
              },
            ),
          ],
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            controller: _amount,
            autofocus: editing == null,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            textInputAction: TextInputAction.next,
            textAlign: TextAlign.center,
            style: t.displaySmall?.copyWith(fontWeight: FontWeight.w600),
            decoration: InputDecoration(
              hintText: s.amountHint,
              suffixText: '€',
              border: InputBorder.none,
              labelText: s.amount,
              floatingLabelAlignment: FloatingLabelAlignment.center,
              floatingLabelBehavior: FloatingLabelBehavior.always,
            ),
          ),
          const SizedBox(height: 12),
          Text(s.category, style: t.labelLarge),
          const SizedBox(height: 8),
          CategoryPicker(
            selected: _category,
            onSelected: (id) => setState(() => _category = id),
          ),
          const SizedBox(height: 16),
          RawAutocomplete<Expense>(
            textEditingController: _desc,
            focusNode: _descFocus,
            displayStringForOption: (e) => e.description,
            optionsBuilder: (value) {
              final q = value.text.trim().toLowerCase();
              if (q.isEmpty) return const [];
              final seen = <String>{};
              return store.expenses
                  .where((e) =>
                      e.description.toLowerCase().startsWith(q) &&
                      seen.add(e.description.toLowerCase()))
                  .take(4);
            },
            // A suggestion also brings its category.
            onSelected: (e) => setState(() => _category ??= e.categoryId),
            fieldViewBuilder: (c, controller, focus, submit) => TextField(
              controller: controller,
              focusNode: focus,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(labelText: s.descriptionOptional),
            ),
            optionsViewBuilder: (c, select, options) => Align(
              alignment: Alignment.topLeft,
              child: Material(
                elevation: 4,
                borderRadius: BorderRadius.circular(8),
                child: SizedBox(
                  width: MediaQuery.sizeOf(c).width - 32,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (final e in options)
                        ListTile(
                          dense: true,
                          title: Text(e.description),
                          subtitle: Text(s.categoryName(store.category(e.categoryId))),
                          onTap: () => select(e),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          DateField(label: s.date, date: _date, onChanged: (d) => setState(() => _date = d)),
          const SizedBox(height: 16),
          Text(s.paymentMethod, style: t.labelLarge),
          const SizedBox(height: 8),
          MethodPicker(selected: _method, onSelected: (m) => setState(() => _method = m)),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: EdgeInsets.fromLTRB(16, 8, 16, 12 + MediaQuery.viewInsetsOf(context).bottom),
          child: FilledButton(
            onPressed: _save,
            child: Padding(padding: const EdgeInsets.all(12), child: Text(s.save)),
          ),
        ),
      ),
    );
  }
}

class CategoryPicker extends StatelessWidget {
  const CategoryPicker({super.key, required this.selected, required this.onSelected});
  final String? selected;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    final v = Viz.of(context);
    final s = S.of(context);
    return Wrap(spacing: 8, runSpacing: 4, children: [
      for (final c in StoreScope.of(context).categories)
        ChoiceChip(
          avatar: Icon(categoryIcon(c), size: 18, color: v.slot(c.colorSlot)),
          label: Text(s.categoryName(c)),
          selected: selected == c.id,
          showCheckmark: false,
          onSelected: (_) => onSelected(c.id),
        ),
    ]);
  }
}

class MethodPicker extends StatelessWidget {
  const MethodPicker({super.key, required this.selected, required this.onSelected});
  final PaymentMethod selected;
  final ValueChanged<PaymentMethod> onSelected;

  @override
  Widget build(BuildContext context) => Wrap(spacing: 8, runSpacing: 4, children: [
        for (final m in PaymentMethod.values)
          ChoiceChip(
            label: Text(S.of(context).method(m)),
            selected: selected == m,
            onSelected: (_) => onSelected(m),
          ),
      ]);
}

class DateField extends StatelessWidget {
  const DateField({super.key, required this.date, required this.onChanged, required this.label});
  final DateTime date;
  final ValueChanged<DateTime> onChanged;
  final String label;

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: () async {
          final d = await showDatePicker(
            context: context,
            initialDate: date,
            firstDate: DateTime(1990),
            lastDate: DateTime(2100),
          );
          if (d != null) onChanged(dayOnly(d));
        },
        child: InputDecorator(
          decoration: InputDecoration(
              labelText: label, suffixIcon: const Icon(Icons.calendar_today_outlined)),
          child: Text(dayLong(date)),
        ),
      );
}
