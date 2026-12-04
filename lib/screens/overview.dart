import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../format.dart';
import '../l10n.dart';
import '../stats.dart';
import '../store.dart';
import '../theme.dart';
import '../widgets.dart';
import 'category_detail.dart';

class OverviewScreen extends StatefulWidget {
  const OverviewScreen({super.key, required this.onSeeAll});
  final VoidCallback onSeeAll;

  @override
  State<OverviewScreen> createState() => _OverviewScreenState();
}

class _OverviewScreenState extends State<OverviewScreen> {
  int _offset = 0;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final store = StoreScope.of(context);
    final today = store.today;
    final month = DateTime(today.year, today.month + _offset);
    final prev = DateTime(month.year, month.month - 1);
    final es = inMonth(store.expenses, month).toList();
    final spent = total(es);
    final days = daysInMonth(month.year, month.month);
    final isCurrent = _offset == 0;
    // In the current month, compare the same number of days.
    final untilDay = isCurrent ? today.day : days;
    final prevDays = daysInMonth(prev.year, prev.month);
    final prevEs = inMonth(store.expenses, prev)
        .where((e) => !isCurrent || e.date.day <= today.day);
    final t = Theme.of(context).textTheme;
    final v = Viz.of(context);
    final budget = store.monthlyBudget;
    final future = total(es.where((e) => e.date.isAfter(today)));

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
        children: [
          PeriodSwitcher(
            label: monthYear(month),
            onShift: (d) => setState(() => _offset += d),
            onTap: () => setState(() => _offset = 0),
          ),
          const SizedBox(height: 8),
          Section(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(s.spentThisMonth, style: t.bodyMedium?.copyWith(color: v.ink2)),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(euro(spent),
                      style: t.displayMedium?.copyWith(fontWeight: FontWeight.w600)),
                ),
                const SizedBox(height: 4),
                DeltaText(
                  now: spent - (isCurrent ? future : 0),
                  before: total(prevEs),
                  versus: isCurrent
                      ? s.vsFirstDays(min(today.day, prevDays), prev.month)
                      : s.vsMonth(prev.month),
                ),
                if (budget != null) ...[
                  const SizedBox(height: 16),
                  BudgetMeter(spent: spent, budget: budget),
                ],
              ],
            ),
          ),
          if (es.isEmpty)
            EmptyState(icon: Icons.savings_outlined, text: s.noExpensesMonth)
          else ...[
            TileRow([
              StatTile(
                label: s.dailyAverage,
                value: euro(((spent - (isCurrent ? future : 0)) / untilDay).round()),
                note: s.expenseCount(es.length),
              ),
              // In the first days of the month the estimate swings too much to help.
              if (isCurrent && today.day >= 5)
                StatTile(
                  label: s.monthForecast,
                  value: euro(monthForecast(store.expenses, store.recurring, today)),
                  note: budget == null ? null : s.budgetNote(budget),
                )
              else
                StatTile(
                  label: s.highestExpense,
                  value: euro(es.map((e) => e.amountCents).reduce(max)),
                ),
            ]),
            Section(
              title: s.monthTrend,
              subtitle: s.runningTotalByDay,
              child: CompareLines(
                current: cumulativeMonth(store.expenses, month, untilDay),
                previous: cumulativeMonth(store.expenses, prev, prevDays),
                currentName: monthName(month.month),
                previousName: monthName(prev.month),
                length: max(days, prevDays),
                label: (i) => '${i + 1}',
                interval: 5,
              ),
            ),
            Section(
              title: s.byCategory,
              child: RankedBars([
                for (final x in totalsBy(es, (e) => store.category(e.categoryId).id))
                  BarItem(
                    s.categoryName(store.category(x.key)),
                    x.value,
                    leading: CategoryAvatar(store.category(x.key), size: 36),
                    budget: store.category(x.key).budgetCents,
                    onTap: () => openCategoryDetail(context, x.key, month.year),
                  ),
              ]),
            ),
            Section(
              title: s.latestExpenses,
              trailing: TextButton(onPressed: widget.onSeeAll, child: Text(s.seeAll)),
              child: Column(children: [
                for (final e in es.take(5)) ExpenseTile(e, showDate: true, padding: 0),
              ]),
            ),
          ],
        ],
      ),
    );
  }
}
