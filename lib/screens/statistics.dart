import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../format.dart';
import '../l10n.dart';
import '../stats.dart';
import '../store.dart';
import '../theme.dart';
import '../widgets.dart';
import 'category_detail.dart';

class StatisticsScreen extends StatefulWidget {
  const StatisticsScreen({super.key});

  @override
  State<StatisticsScreen> createState() => _StatisticsScreenState();
}

class _StatisticsScreenState extends State<StatisticsScreen> {
  int? _selected;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final store = StoreScope.of(context);
    final today = store.today;
    final year = _selected ?? today.year;
    final isCurrent = year == today.year;
    final es = inYear(store.expenses, year).toList();
    final sum = total(es);
    final months = monthlyTotals(store.expenses, year);
    final avg = monthlyAverage(months, year, today);
    final lastYear = inYear(store.expenses, year - 1);
    // In the current year, compare up to today.
    final cut = DateTime(year - 1, today.month, today.day);
    final before =
        total(isCurrent ? lastYear.where((e) => !e.date.isAfter(cut)) : lastYear);
    final now = total(isCurrent ? es.where((e) => !e.date.isAfter(today)) : es);
    final peak = months.reduce(max);
    final days = weekdayTotals(es);
    final t = Theme.of(context).textTheme;
    final v = Viz.of(context);
    final top = [...es]..sort((a, b) => b.amountCents.compareTo(a.amountCents));

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
        children: [
          PeriodSwitcher(
            label: s.year(year),
            onShift: (d) => setState(() => _selected = year + d),
            onTap: () => setState(() => _selected = null),
          ),
          const SizedBox(height: 8),
          Section(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(s.spentInYear(year), style: t.bodyMedium?.copyWith(color: v.ink2)),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(euro(sum),
                      style: t.displayMedium?.copyWith(fontWeight: FontWeight.w600)),
                ),
                const SizedBox(height: 4),
                DeltaText(
                  now: now,
                  before: before,
                  versus: isCurrent ? s.vsSamePeriod(year - 1) : s.vsYear(year - 1),
                ),
              ],
            ),
          ),
          if (es.isEmpty)
            EmptyState(icon: Icons.insights_outlined, text: s.statsEmpty)
          else ...[
            TileRow([
              StatTile(label: s.monthlyAverage, value: euro(avg)),
              StatTile(
                label: s.priciestMonth,
                value: euro(peak),
                note: monthName(months.indexOf(peak) + 1),
              ),
            ]),
            Section(
              title: s.monthByMonth,
              subtitle: s.monthByMonthHint,
              child: Columns(
                values: months,
                average: avg,
                highlight: isCurrent ? today.month - 1 : null,
                label: (i) => monthShort(i + 1)[0].toUpperCase(),
                tooltip: (i) => '${monthName(i + 1)}\n${euro(months[i])}',
              ),
            ),
            Section(
              title: s.compareWith(year - 1),
              subtitle: s.runningTotal,
              child: CompareLines(
                current: cumulativeYear(store.expenses, year, isCurrent ? today.month : 12),
                previous: cumulativeYear(store.expenses, year - 1, 12),
                currentName: '$year',
                previousName: '${year - 1}',
                length: 12,
                label: (i) => i >= 0 && i < 12 ? monthShort(i + 1)[0].toUpperCase() : '',
                interval: 1,
              ),
            ),
            Section(
              title: s.byCategory,
              subtitle: s.tapForTrend,
              child: RankedBars([
                for (final x in totalsBy(es, (e) => store.category(e.categoryId).id))
                  BarItem(
                    s.categoryName(store.category(x.key)),
                    x.value,
                    leading: CategoryAvatar(store.category(x.key), size: 36),
                    onTap: () => openCategoryDetail(context, x.key, year),
                  ),
              ]),
            ),
            Section(
              title: s.weekdays,
              subtitle: s.weekdaysHint,
              child: Columns(
                values: days,
                label: (i) => weekdayShort(i + 1),
                tooltip: (i) => '${weekdayName(i + 1)}\n${euro(days[i])}',
              ),
            ),
            Section(
              title: s.paymentMethod,
              child: RankedBars([
                for (final x in totalsBy(es, (e) => e.method)) BarItem(s.method(x.key), x.value),
              ]),
            ),
            Section(
              title: s.topExpenses,
              child: Column(children: [
                for (final e in top.take(5)) ExpenseTile(e, showDate: true, padding: 0),
              ]),
            ),
            Section(
              title: s.monthlyTable,
              child: Column(children: [
                for (var m = 0; m < 12; m++)
                  if (months[m] > 0)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Row(children: [
                        Expanded(child: Text(monthName(m + 1))),
                        Text(
                          euro(months[m]),
                          style: const TextStyle(fontFeatures: [FontFeature.tabularFigures()]),
                        ),
                      ]),
                    ),
              ]),
            ),
          ],
        ],
      ),
    );
  }
}
