import 'package:material_ui/material_ui.dart';

import '../format.dart';
import '../l10n.dart';
import '../models.dart';
import '../stats.dart';
import '../store.dart';
import '../theme.dart';
import '../widgets.dart';

class MovementsScreen extends StatefulWidget {
  const MovementsScreen({super.key});

  @override
  State<MovementsScreen> createState() => _MovementsScreenState();
}

class _MovementsScreenState extends State<MovementsScreen> {
  final _search = TextEditingController();
  String? _category;
  PaymentMethod? _method;
  DateTimeRange? _range;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<T?> _choose<T>(String title, List<(T, String)> options) => showModalBottomSheet<T>(
        context: context,
        isScrollControlled: true,
        showDragHandle: true,
        builder: (c) => SafeArea(
          child: ListView(
            shrinkWrap: true,
            children: [
              ListTile(title: Text(title, style: Theme.of(c).textTheme.titleMedium)),
              for (final (value, label) in options)
                ListTile(title: Text(label), onTap: () => Navigator.pop(c, value)),
            ],
          ),
        ),
      );

  Widget _filter(String label, bool on, VoidCallback pick, VoidCallback clear) => Padding(
        padding: const EdgeInsets.only(right: 8),
        child: InputChip(
          label: Text(label),
          selected: on,
          showCheckmark: false,
          onPressed: pick,
          onDeleted: on ? clear : null,
        ),
      );

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final store = StoreScope.of(context);
    final today = store.today;
    final q = _search.text.trim().toLowerCase();
    final list = store.expenses.where((e) {
      if (_category != null && e.categoryId != _category) return false;
      if (_method != null && e.method != _method) return false;
      if (_range case final r?) {
        if (e.date.isBefore(r.start) || e.date.isAfter(r.end)) return false;
      }
      return q.isEmpty ||
          e.description.toLowerCase().contains(q) ||
          s.categoryName(store.category(e.categoryId)).toLowerCase().contains(q) ||
          amountInput(e.amountCents).contains(q);
    }).toList();

    // Day headings and expenses in a single lazy list.
    final rows = <Object>[];
    final dayTotals = <DateTime, int>{};
    for (final e in list) {
      if (!dayTotals.containsKey(e.date)) rows.add(e.date);
      dayTotals[e.date] = (dayTotals[e.date] ?? 0) + e.amountCents;
      rows.add(e);
    }
    final v = Viz.of(context);
    final t = Theme.of(context).textTheme;

    return SafeArea(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: TextField(
            controller: _search,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              hintText: s.searchHint,
              prefixIcon: const Icon(Icons.search),
              isDense: true,
              suffixIcon: q.isEmpty
                  ? null
                  : IconButton(
                      tooltip: s.clear,
                      icon: const Icon(Icons.close),
                      onPressed: () => setState(_search.clear),
                    ),
            ),
          ),
        ),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(children: [
            _filter(
              _range == null ? s.period : '${dayShort(_range!.start)} – ${dayShort(_range!.end)}',
              _range != null,
              () async {
                final r = await showDateRangePicker(
                  context: context,
                  firstDate: DateTime(2000),
                  lastDate: DateTime(today.year + 5, 12, 31),
                  initialDateRange: _range,
                );
                if (r != null && mounted) setState(() => _range = r);
              },
              () => setState(() => _range = null),
            ),
            _filter(
              _category == null ? s.category : s.categoryName(store.category(_category!)),
              _category != null,
              () async {
                final c = await _choose(
                    s.category, [for (final c in store.categories) (c.id, s.categoryName(c))]);
                if (c != null && mounted) setState(() => _category = c);
              },
              () => setState(() => _category = null),
            ),
            _filter(
              _method == null ? s.methodLabel : s.method(_method!),
              _method != null,
              () async {
                final m = await _choose(
                    s.methodLabel, [for (final m in PaymentMethod.values) (m, s.method(m))]);
                if (m != null && mounted) setState(() => _method = m);
              },
              () => setState(() => _method = null),
            ),
          ]),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
          child: Row(children: [
            Expanded(
              child: Text(s.expenseCount(list.length),
                  style: TextStyle(color: v.ink2)),
            ),
            Text(s.total(total(list)), style: t.titleSmall),
          ]),
        ),
        Expanded(
          child: rows.isEmpty
              ? SingleChildScrollView(
                  child: EmptyState(icon: Icons.receipt_long_outlined, text: s.noExpensesFound))
              : ListView.builder(
                  padding: const EdgeInsets.only(bottom: 96),
                  itemCount: rows.length,
                  itemBuilder: (context, i) {
                    final r = rows[i];
                    if (r is DateTime) {
                      return Padding(
                        padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
                        child: Row(children: [
                          Expanded(
                              child: Text(dayHeader(r, today, s.today, s.yesterday),
                                  style: t.labelLarge?.copyWith(color: v.ink2))),
                          Text(euro(dayTotals[r]!),
                              style: t.labelLarge?.copyWith(color: v.ink2)),
                        ]),
                      );
                    }
                    final e = r as Expense;
                    return Dismissible(
                      key: ValueKey(e.id),
                      direction: DismissDirection.endToStart,
                      background: Container(
                        color: v.critical,
                        alignment: Alignment.centerRight,
                        padding: const EdgeInsets.only(right: 24),
                        child: const Icon(Icons.delete_outline, color: Colors.white),
                      ),
                      // Delete before it disappears: the list follows the data.
                      confirmDismiss: (_) async {
                        await deleteWithUndo(context, e);
                        return false;
                      },
                      child: ExpenseTile(e),
                    );
                  },
                ),
        ),
      ]),
    );
  }
}
