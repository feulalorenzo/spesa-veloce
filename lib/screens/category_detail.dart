import 'package:material_ui/material_ui.dart';

import '../format.dart';
import '../l10n.dart';
import '../stats.dart';
import '../store.dart';
import '../widgets.dart';

void openCategoryDetail(BuildContext context, String id, int year) =>
    Navigator.push(context,
        MaterialPageRoute<void>(builder: (_) => CategoryDetail(id: id, year: year)));

/// How a single category went over one year.
class CategoryDetail extends StatefulWidget {
  const CategoryDetail({super.key, required this.id, required this.year});
  final String id;
  final int year;

  @override
  State<CategoryDetail> createState() => _CategoryDetailState();
}

class _CategoryDetailState extends State<CategoryDetail> {
  late int _year = widget.year;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final store = StoreScope.of(context);
    final c = store.category(widget.id);
    final all = store.expenses.where((e) => store.category(e.categoryId).id == c.id);
    final es = inYear(all, _year).toList();
    final months = monthlyTotals(all, _year);
    final avg = monthlyAverage(months, _year, store.today);
    return Scaffold(
      appBar: AppBar(title: Text(s.categoryName(c))),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        children: [
          PeriodSwitcher(
            label: '$_year',
            onShift: (d) => setState(() => _year += d),
            onTap: () => setState(() => _year = store.today.year),
          ),
          const SizedBox(height: 8),
          TileRow([
            StatTile(label: s.totalIn(_year), value: euro(total(es))),
            StatTile(label: s.monthlyAverage, value: euro(avg)),
          ]),
          if (es.isEmpty)
            EmptyState(icon: Icons.inbox_outlined, text: s.noExpensesYear)
          else ...[
            Section(
              title: s.monthByMonthShort,
              subtitle: s.lineIsAverage,
              child: Columns(
                values: months,
                average: avg,
                label: (i) => monthShort(i + 1)[0].toUpperCase(),
                tooltip: (i) => '${monthName(i + 1)}\n${euro(months[i])}',
              ),
            ),
            Card(
              clipBehavior: Clip.antiAlias,
              child: Column(children: [
                for (final e in es.take(100)) ExpenseTile(e, showDate: true),
              ]),
            ),
          ],
        ],
      ),
    );
  }
}
