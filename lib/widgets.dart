import 'dart:math';

import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';

import 'format.dart';
import 'l10n.dart';
import 'models.dart';
import 'screens/expense_form.dart';
import 'store.dart';
import 'theme.dart';

class Section extends StatelessWidget {
  const Section({super.key, this.title, this.subtitle, this.trailing, required this.child});
  final String? title;
  final String? subtitle;
  final Widget? trailing;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (title != null)
                Row(children: [
                  Expanded(child: Text(title!, style: t.titleMedium)),
                  ?trailing,
                ]),
              if (subtitle != null)
                Text(subtitle!, style: t.bodySmall?.copyWith(color: Viz.of(context).ink2)),
              if (title != null) const SizedBox(height: 12),
              child,
            ],
          ),
        ),
      ),
    );
  }
}

class CategoryAvatar extends StatelessWidget {
  const CategoryAvatar(this.category, {super.key, this.size = 40});
  final Category category;
  final double size;

  @override
  Widget build(BuildContext context) {
    final c = Viz.of(context).slot(category.colorSlot);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: c.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(size * 0.3),
      ),
      child: Icon(categoryIcon(category), color: c, size: size * 0.55),
    );
  }
}

/// Arrows to move to another month or year.
class PeriodSwitcher extends StatelessWidget {
  const PeriodSwitcher({super.key, required this.label, required this.onShift, this.onTap});
  final String label;
  final void Function(int) onShift;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          IconButton(
              tooltip: S.of(context).previous,
              onPressed: () => onShift(-1),
              icon: const Icon(Icons.chevron_left)),
          TextButton(
            onPressed: onTap,
            child: Text(label, style: Theme.of(context).textTheme.titleMedium),
          ),
          IconButton(
              tooltip: S.of(context).next,
              onPressed: () => onShift(1),
              icon: const Icon(Icons.chevron_right)),
        ],
      );
}

/// Change against a period: icon plus text, never color alone.
class DeltaText extends StatelessWidget {
  const DeltaText({super.key, required this.now, required this.before, required this.versus});
  final int now;
  final int before;
  final String versus;

  @override
  Widget build(BuildContext context) {
    final v = Viz.of(context);
    final style = Theme.of(context).textTheme.bodyMedium?.copyWith(color: v.ink2);
    final s = S.of(context);
    if (before == 0) return Text(s.nothingToCompare, style: style);
    final pct = ((now - before) / before * 100).round();
    final icon = pct > 0
        ? Icons.trending_up
        : pct < 0
            ? Icons.trending_down
            : Icons.trending_flat;
    final color = pct > 0 ? v.critical : (pct < 0 ? v.good : v.ink2);
    return Row(children: [
      Icon(icon, size: 18, color: color),
      const SizedBox(width: 6),
      Expanded(
        child: Text(s.delta(pct, versus, before), style: style),
      ),
    ]);
  }
}

class StatTile extends StatelessWidget {
  const StatTile({super.key, required this.label, required this.value, this.note});
  final String label;
  final String value;
  final String? note;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final v = Viz.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: t.bodySmall?.copyWith(color: v.ink2)),
            const SizedBox(height: 4),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(value, style: t.titleLarge?.copyWith(fontWeight: FontWeight.w600)),
            ),
            if (note != null) Text(note!, style: t.bodySmall?.copyWith(color: v.ink2)),
          ],
        ),
      ),
    );
  }
}

/// A row of tiles of equal height.
class TileRow extends StatelessWidget {
  const TileRow(this.tiles, {super.key});
  final List<StatTile> tiles;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (i, t) in tiles.indexed) ...[
                if (i > 0) const SizedBox(width: 12),
                Expanded(child: t),
              ],
            ],
          ),
        ),
      );
}

/// Budget used: accent, then warning, then critical, always with text.
class BudgetMeter extends StatelessWidget {
  const BudgetMeter({super.key, required this.spent, required this.budget});
  final int spent;
  final int budget;

  @override
  Widget build(BuildContext context) {
    final v = Viz.of(context);
    final r = spent / budget;
    final color = r > 1 ? v.critical : (r >= 0.85 ? v.warning : v.accent);
    final left = budget - spent;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: min(r, 1),
            minHeight: 8,
            color: color,
            backgroundColor: Color.lerp(v.surface, color, 0.22),
          ),
        ),
        const SizedBox(height: 6),
        Row(children: [
          if (r >= 0.85) ...[
            Icon(r > 1 ? Icons.error_outline : Icons.warning_amber, size: 16, color: color),
            const SizedBox(width: 4),
          ],
          Expanded(
            child: Text(
              left >= 0
                  ? S.of(context).budgetLeft(left, budget)
                  : S.of(context).budgetOver(-left),
              style: Theme.of(context).textTheme.bodySmall?.copyWith(color: v.ink2),
            ),
          ),
          Text('${(r * 100).round()}%', style: Theme.of(context).textTheme.bodySmall),
        ]),
      ],
    );
  }
}

class BarItem {
  const BarItem(this.label, this.value, {this.leading, this.onTap, this.budget});
  final String label;
  final int value;
  final Widget? leading;
  final VoidCallback? onTap;
  final int? budget;
}

/// Ranked horizontal bars, one color, value always written.
class RankedBars extends StatelessWidget {
  const RankedBars(this.items, {super.key});
  final List<BarItem> items;

  @override
  Widget build(BuildContext context) {
    final v = Viz.of(context);
    final t = Theme.of(context).textTheme;
    final top = items.fold(1, (m, i) => max(m, i.value));
    final sum = items.fold(0, (s, i) => s + i.value);
    return Column(
      children: [
        for (final i in items)
          InkWell(
            onTap: i.onTap,
            borderRadius: BorderRadius.circular(8),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 7),
              child: Row(children: [
                if (i.leading != null) ...[i.leading!, const SizedBox(width: 12)],
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(children: [
                        Expanded(child: Text(i.label, overflow: TextOverflow.ellipsis)),
                        const SizedBox(width: 8),
                        Text(euro(i.value),
                            style: t.bodyMedium?.copyWith(fontWeight: FontWeight.w600)),
                        SizedBox(
                          width: 44,
                          child: Text('${sum == 0 ? 0 : (i.value / sum * 100).round()}%',
                              textAlign: TextAlign.end,
                              style: t.bodySmall?.copyWith(color: v.ink2)),
                        ),
                      ]),
                      const SizedBox(height: 4),
                      if (i.budget case final b?)
                        BudgetMeter(spent: i.value, budget: b)
                      else
                        FractionallySizedBox(
                          widthFactor: max(0.01, i.value / top),
                          child: Container(
                            height: 8,
                            decoration: BoxDecoration(
                              color: v.accent,
                              borderRadius:
                                  const BorderRadius.horizontal(right: Radius.circular(4)),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                if (i.onTap != null) Icon(Icons.chevron_right, size: 18, color: v.ink2),
              ]),
            ),
          ),
      ],
    );
  }
}

/// A round step for the value axis, in cents.
double _niceStep(int maxCents) {
  final raw = max(maxCents, 1000) / 4;
  final mag = pow(10, (log(raw) / ln10).floor()).toDouble();
  for (final k in [1, 2, 2.5, 5, 10]) {
    if (k * mag >= raw) return k * mag;
  }
  return 10 * mag;
}

FlTitlesData _titles(BuildContext context, double step, Widget Function(double) bottom,
    {double? interval}) {
  final style = Theme.of(context).textTheme.labelSmall?.copyWith(color: Viz.of(context).ink2);
  return FlTitlesData(
    topTitles: const AxisTitles(),
    rightTitles: const AxisTitles(),
    leftTitles: AxisTitles(
      sideTitles: SideTitles(
        showTitles: true,
        reservedSize: 56,
        interval: step,
        getTitlesWidget: (x, m) =>
            SideTitleWidget(meta: m, child: Text(euroShort(x), style: style)),
      ),
    ),
    bottomTitles: AxisTitles(
      sideTitles: SideTitles(
        showTitles: true,
        reservedSize: 26,
        interval: interval,
        getTitlesWidget: (x, m) => SideTitleWidget(
            meta: m, child: DefaultTextStyle.merge(style: style, child: bottom(x))),
      ),
    ),
  );
}

FlGridData _grid(BuildContext context, double step) => FlGridData(
      drawVerticalLine: false,
      horizontalInterval: step,
      getDrawingHorizontalLine: (_) =>
          FlLine(color: Viz.of(context).grid, strokeWidth: 1),
    );

FlBorderData _baseline(BuildContext context) => FlBorderData(
      show: true,
      border: Border(bottom: BorderSide(color: Viz.of(context).muted)),
    );

/// Vertical columns; [highlight] uses the accent, the others gray.
class Columns extends StatelessWidget {
  const Columns({
    super.key,
    required this.values,
    required this.label,
    required this.tooltip,
    this.highlight,
    this.average,
  });

  final List<int> values;
  final String Function(int) label;
  final String Function(int) tooltip;
  final int? highlight;
  final int? average;

  @override
  Widget build(BuildContext context) {
    final v = Viz.of(context);
    final step = _niceStep(values.fold(average ?? 0, max));
    final top = values.fold(average ?? 0, max);
    return SizedBox(
      height: 200,
      child: BarChart(BarChartData(
        maxY: max(1, (top / step).ceil()) * step,
        gridData: _grid(context, step),
        borderData: _baseline(context),
        titlesData: _titles(context, step, (x) => Text(label(x.toInt()))),
        extraLinesData: ExtraLinesData(horizontalLines: [
          if (average != null && average! > 0)
            HorizontalLine(y: average!.toDouble(), color: v.ink2, strokeWidth: 1),
        ]),
        barTouchData: BarTouchData(
          touchExtraThreshold: const EdgeInsets.symmetric(horizontal: 10),
          touchTooltipData: BarTouchTooltipData(
            fitInsideHorizontally: true,
            fitInsideVertically: true,
            getTooltipColor: (_) => v.ink,
            getTooltipItem: (_, i, _, _) =>
                BarTooltipItem(tooltip(i), TextStyle(color: v.surface)),
          ),
        ),
        barGroups: [
          for (final (i, x) in values.indexed)
            BarChartGroupData(x: i, barRods: [
              BarChartRodData(
                toY: x.toDouble(),
                width: 14,
                color: highlight == null || highlight == i ? v.accent : v.muted,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
              ),
            ]),
        ],
      )),
    );
  }
}

/// Current line (accent, with area) against a comparison period (gray).
class CompareLines extends StatelessWidget {
  const CompareLines({
    super.key,
    required this.current,
    required this.previous,
    required this.currentName,
    required this.previousName,
    required this.length,
    required this.label,
    required this.interval,
  });

  final List<int> current;
  final List<int> previous;
  final String currentName;
  final String previousName;
  final int length;
  final String Function(int) label;
  final double interval;

  @override
  Widget build(BuildContext context) {
    final v = Viz.of(context);
    final top = [...current, ...previous].fold(0, max);
    final step = _niceStep(top);
    LineChartBarData line(List<int> ys, Color c, bool area) => LineChartBarData(
          spots: [for (final (i, y) in ys.indexed) FlSpot(i.toDouble(), y.toDouble())],
          color: c,
          barWidth: 2,
          isStrokeCapRound: true,
          isStrokeJoinRound: true,
          dotData: FlDotData(
            checkToShowDot: (s, d) => s == d.spots.last,
            getDotPainter: (_, _, _, _) => FlDotCirclePainter(
                radius: 4, color: c, strokeWidth: 2, strokeColor: v.surface),
          ),
          belowBarData: BarAreaData(show: area, color: c.withValues(alpha: 0.1)),
        );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(spacing: 16, children: [
          _Legend(color: v.accent, text: currentName),
          _Legend(color: v.muted, text: previousName),
        ]),
        const SizedBox(height: 12),
        SizedBox(
          height: 200,
          child: LineChart(LineChartData(
            minX: 0,
            maxX: max(1, length - 1).toDouble(),
            minY: 0,
            maxY: max(1, (top / step).ceil()) * step,
            gridData: _grid(context, step),
            borderData: _baseline(context),
            titlesData: _titles(context, step, (x) => Text(label(x.toInt())), interval: interval),
            lineTouchData: LineTouchData(
              touchTooltipData: LineTouchTooltipData(
                fitInsideHorizontally: true,
                fitInsideVertically: true,
                getTooltipColor: (_) => v.ink,
                getTooltipItems: (spots) => [
                  for (final s in spots)
                    LineTooltipItem(
                      '${s.barIndex == 0 ? previousName : currentName}: ${euro(s.y.round())}',
                      TextStyle(color: v.surface, fontSize: 12),
                    ),
                ],
              ),
            ),
            lineBarsData: [
              line(previous, v.muted, false),
              line(current, v.accent, true),
            ],
          )),
        ),
      ],
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend({required this.color, required this.text});
  final Color color;
  final String text;

  @override
  Widget build(BuildContext context) => Row(mainAxisSize: MainAxisSize.min, children: [
        Container(width: 14, height: 3, color: color),
        const SizedBox(width: 6),
        Text(text, style: Theme.of(context).textTheme.bodySmall),
      ]);
}

class ExpenseTile extends StatelessWidget {
  const ExpenseTile(this.expense, {super.key, this.showDate = false, this.padding = 16});
  final Expense expense;
  final bool showDate;
  final double padding;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final c = StoreScope.of(context).category(expense.categoryId);
    final name = s.categoryName(c);
    final desc = expense.description;
    return ListTile(
      contentPadding: EdgeInsets.symmetric(horizontal: padding),
      leading: CategoryAvatar(c),
      title: Text(desc.isEmpty ? name : desc, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: Text(
        [
          if (showDate) dayShort(expense.date),
          if (desc.isNotEmpty) name,
          s.method(expense.method),
          if (expense.recurringId != null) s.recurringTag,
        ].join(' · '),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      trailing: Text(euro(expense.amountCents),
          style: Theme.of(context).textTheme.titleSmall),
      onTap: () => openExpenseForm(context, expense: expense),
    );
  }
}

class EmptyState extends StatelessWidget {
  const EmptyState({super.key, required this.icon, required this.text});
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final v = Viz.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 24),
      child: Column(children: [
        Icon(icon, size: 48, color: v.muted),
        const SizedBox(height: 12),
        Text(text, textAlign: TextAlign.center, style: TextStyle(color: v.ink2)),
      ]),
    );
  }
}

void toast(BuildContext context, String text, {SnackBarAction? action}) {
  ScaffoldMessenger.of(context)
    ..clearSnackBars()
    ..showSnackBar(SnackBar(
      content: Text(text),
      action: action,
      persist: false,
    ));
}

Future<bool> confirm(BuildContext context, String title, String text, String action) async =>
    await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(title),
        content: Text(text),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: Text(S.of(context).cancel)),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: Text(action)),
        ],
      ),
    ) ??
    false;

/// Deletes, with the option to undo.
Future<void> deleteWithUndo(BuildContext context, Expense e) async {
  final store = StoreScope.read(context);
  final s = S.of(context);
  final messenger = ScaffoldMessenger.of(context);
  await store.deleteExpense(e.id);
  messenger
    ..clearSnackBars()
    ..showSnackBar(SnackBar(
      content: Text(s.deleted(e.amountCents)),
      persist: false,
      action: SnackBarAction(label: s.undo, onPressed: () => store.saveExpense(e)),
    ));
}
