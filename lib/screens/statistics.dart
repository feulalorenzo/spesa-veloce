import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../format.dart';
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
    final store = StoreScope.of(context);
    final today = store.today;
    final year = _selected ?? today.year;
    final isCurrent = year == today.year;
    final es = inYear(store.expenses, year).toList();
    final sum = total(es);
    final months = monthlyTotals(store.expenses, year);
    final avg = monthlyAverage(months, year, today);
    final lastYear = inYear(store.expenses, year - 1);
    // Nell'anno in corso si confronta fino a oggi.
    final cut = DateTime(year - 1, today.month, today.day);
    final before =
        total(isCurrent ? lastYear.where((e) => !e.date.isAfter(cut)) : lastYear);
    final now = total(isCurrent ? es.where((e) => !e.date.isAfter(today)) : es);
    final peak = months.reduce(max);
    final days = weekdayTotals(es);
    final t = Theme.of(context).textTheme;
    final v = Viz.of(context);
    final top = [...es]..sort((a, b) => b.amountCents.compareTo(a.amountCents));
    const weekdays = ['Lunedì', 'Martedì', 'Mercoledì', 'Giovedì', 'Venerdì', 'Sabato', 'Domenica'];

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
        children: [
          PeriodSwitcher(
            label: 'Anno $year',
            onShift: (d) => setState(() => _selected = year + d),
            onTap: () => setState(() => _selected = null),
          ),
          const SizedBox(height: 8),
          Section(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Speso nel $year', style: t.bodyMedium?.copyWith(color: v.ink2)),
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
                  versus: isCurrent ? 'allo stesso periodo del ${year - 1}' : 'al ${year - 1}',
                ),
              ],
            ),
          ),
          if (es.isEmpty)
            const EmptyState(
                icon: Icons.insights_outlined,
                text: 'I grafici compariranno qui appena ci sono spese in questo anno.')
          else ...[
            TileRow([
              StatTile(label: 'Media al mese', value: euro(avg)),
              StatTile(
                label: 'Mese più caro',
                value: euro(peak),
                note: monthName(months.indexOf(peak) + 1),
              ),
            ]),
            Section(
              title: 'Spesa mese per mese',
              subtitle: 'La linea indica la media. Tocca una colonna per il dettaglio.',
              child: Columns(
                values: months,
                average: avg,
                highlight: isCurrent ? today.month - 1 : null,
                label: (i) => monthShort(i + 1)[0].toUpperCase(),
                tooltip: (i) => '${monthName(i + 1)}\n${euro(months[i])}',
              ),
            ),
            Section(
              title: 'Confronto con il ${year - 1}',
              subtitle: 'Totale progressivo',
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
              title: 'Per categoria',
              subtitle: "Tocca per vedere l'andamento",
              child: RankedBars([
                for (final x in totalsBy(es, (e) => store.category(e.categoryId).id))
                  BarItem(
                    store.category(x.key).name,
                    x.value,
                    leading: CategoryAvatar(store.category(x.key), size: 36),
                    onTap: () => openCategoryDetail(context, x.key, year),
                  ),
              ]),
            ),
            Section(
              title: 'Giorni della settimana',
              subtitle: 'Totale speso in ciascun giorno',
              child: Columns(
                values: days,
                label: (i) => weekdays[i].substring(0, 3),
                tooltip: (i) => '${weekdays[i]}\n${euro(days[i])}',
              ),
            ),
            Section(
              title: 'Metodo di pagamento',
              child: RankedBars([
                for (final x in totalsBy(es, (e) => e.method)) BarItem(x.key.label, x.value),
              ]),
            ),
            Section(
              title: 'Spese più alte',
              child: Column(children: [
                for (final e in top.take(5)) ExpenseTile(e, showDate: true, padding: 0),
              ]),
            ),
            Section(
              title: 'Tabella mensile',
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
