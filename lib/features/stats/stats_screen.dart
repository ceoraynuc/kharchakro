import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../domain/models.dart';
import '../../domain/money.dart';
import '../../domain/stats.dart';
import '../../services/settings.dart';
import '../../ui/theme.dart';
import '../../ui/widgets/avatar.dart';
import '../../ui/widgets/basics.dart';
import '../../ui/widgets/entry_tile.dart';

class StatsScreen extends ConsumerStatefulWidget {
  const StatsScreen({super.key});

  @override
  ConsumerState<StatsScreen> createState() => _StatsScreenState();
}

class _StatsScreenState extends ConsumerState<StatsScreen> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final entries = ref.watch(entriesProvider).value ?? const <Entry>[];
    final cur = ref.watch(settingsProvider).currency;
    final now = DateTime.now();
    return LargeTitlePage(
      title: 'Stats',
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 0),
            child: AppleSegmented(labels: const ['Month', 'Category', 'People'], index: _tab, height: 40, onChanged: (i) => setState(() => _tab = i)),
          ),
        ),
        SliverToBoxAdapter(
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 380),
            switchInCurve: Curves.easeOutCubic,
            transitionBuilder: (c, a) => FadeTransition(
              opacity: a,
              child: SlideTransition(
                position: Tween(begin: const Offset(0, 0.03), end: Offset.zero).animate(a),
                child: c,
              ),
            ),
            child: KeyedSubtree(
              key: ValueKey(_tab),
              child: switch (_tab) {
                0 => _MonthView(entries: entries, currency: cur, now: now),
                1 => _CategoryView(entries: entries, currency: cur, now: now),
                _ => const _PeopleView(),
              },
            ),
          ),
        ),
      ],
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(color: p.card, borderRadius: BorderRadius.circular(22)),
      child: child,
    );
  }
}

String _compact(int minor) {
  final v = minor / 100;
  if (v >= 1000000) return '${(v / 1000000).toStringAsFixed(1)}M';
  if (v >= 1000) return '${(v / 1000).toStringAsFixed(v >= 10000 ? 0 : 1)}k';
  return v.toStringAsFixed(0);
}

class _MonthView extends StatelessWidget {
  const _MonthView({required this.entries, required this.currency, required this.now});
  final List<Entry> entries;
  final String currency;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final months = monthlyTotals(entries, currency, now);
    final maxY = months.fold<int>(0, (m, t) => math.max(m, math.max(t.spent, t.earned)));
    final cur = months.last;
    final prev = months[months.length - 2];
    final change = prev.spent == 0 ? null : ((cur.spent - prev.spent) / prev.spent * 100).round();
    return Column(
      children: [
        _Card(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Spent in ${DateFormat('MMMM').format(now)}', style: T.subhead(p.muted).copyWith(fontWeight: FontWeight.w500)),
              const SizedBox(height: 4),
              Text(Money.format(cur.spent, currency), style: T.money(p.text, 34, weight: FontWeight.w700)),
              if (change != null)
                Text(
                  '${change >= 0 ? '▲' : '▼'} ${change.abs()}% vs ${DateFormat('MMMM').format(prev.month)}',
                  style: TextStyle(color: change > 0 ? p.red : p.green, fontSize: 12.5, fontWeight: FontWeight.w700),
                ),
              const SizedBox(height: 18),
              SizedBox(
                height: 200,
                child: maxY == 0
                    ? Center(
                        child: Text('Add expenses and income to see your months', style: TextStyle(color: p.muted)),
                      )
                    : BarChart(
                        BarChartData(
                          maxY: maxY * 1.2,
                          alignment: BarChartAlignment.spaceAround,
                          gridData: FlGridData(
                            drawVerticalLine: false,
                            horizontalInterval: maxY / 3,
                            getDrawingHorizontalLine: (_) => FlLine(color: p.border, strokeWidth: 1, dashArray: [4, 4]),
                          ),
                          borderData: FlBorderData(show: false),
                          barTouchData: BarTouchData(
                            touchTooltipData: BarTouchTooltipData(
                              getTooltipColor: (_) => p.text,
                              getTooltipItem: (g, gi, rod, ri) => BarTooltipItem(
                                '${ri == 0 ? 'Spent' : 'Earned'}\n${Money.format(rod.toY.round(), currency)}',
                                TextStyle(color: p.sheet, fontWeight: FontWeight.w700, fontSize: 12),
                              ),
                            ),
                          ),
                          titlesData: FlTitlesData(
                            topTitles: const AxisTitles(),
                            rightTitles: const AxisTitles(),
                            leftTitles: AxisTitles(
                              sideTitles: SideTitles(
                                showTitles: true,
                                reservedSize: 38,
                                interval: maxY / 3,
                                getTitlesWidget: (v, meta) => SideTitleWidget(
                                  meta: meta,
                                  child: Text(_compact(v.round()), style: TextStyle(color: p.muted, fontSize: 10.5)),
                                ),
                              ),
                            ),
                            bottomTitles: AxisTitles(
                              sideTitles: SideTitles(
                                showTitles: true,
                                getTitlesWidget: (v, meta) => SideTitleWidget(
                                  meta: meta,
                                  child: Text(
                                    DateFormat('MMM').format(months[v.toInt()].month),
                                    style: TextStyle(color: p.muted, fontSize: 11.5, fontWeight: FontWeight.w600),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          barGroups: [
                            for (var i = 0; i < months.length; i++)
                              BarChartGroupData(
                                x: i,
                                barsSpace: 4,
                                barRods: [
                                  BarChartRodData(toY: months[i].spent.toDouble(), color: p.text, width: 10, borderRadius: BorderRadius.circular(5)),
                                  BarChartRodData(toY: months[i].earned.toDouble(), color: p.green, width: 10, borderRadius: BorderRadius.circular(5)),
                                ],
                              ),
                          ],
                        ),
                        duration: const Duration(milliseconds: 600),
                        curve: Curves.easeOutCubic,
                      ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  _Legend(color: p.text, label: 'Spent'),
                  const SizedBox(width: 16),
                  _Legend(color: p.green, label: 'Earned'),
                ],
              ),
            ],
          ),
        ),
        _Card(
          child: Row(
            children: [
              Expanded(
                child: _MiniStat(label: 'Earned this month', value: Money.format(cur.earned, currency)),
              ),
              Expanded(
                child: _MiniStat(label: 'Saved this month', value: '${cur.earned - cur.spent < 0 ? '−' : ''}${Money.format(cur.earned - cur.spent, currency)}'),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _MiniStat extends StatelessWidget {
  const _MiniStat({required this.label, required this.value});
  final String label, value;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: TextStyle(color: p.muted, fontSize: 12.5)),
        const SizedBox(height: 3),
        FittedBox(
          child: Text(
            value,
            style: TextStyle(color: p.text, fontSize: 18, fontWeight: FontWeight.w800),
          ),
        ),
      ],
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend({required this.color, required this.label});
  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Container(
        width: 10,
        height: 10,
        decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(3)),
      ),
      const SizedBox(width: 6),
      Text(
        label,
        style: TextStyle(color: context.pal.muted, fontSize: 12.5, fontWeight: FontWeight.w600),
      ),
    ],
  );
}

class _CategoryView extends StatefulWidget {
  const _CategoryView({required this.entries, required this.currency, required this.now});
  final List<Entry> entries;
  final String currency;
  final DateTime now;

  @override
  State<_CategoryView> createState() => _CategoryViewState();
}

class _CategoryViewState extends State<_CategoryView> {
  int _touched = -1;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final cats = categoryTotals(widget.entries, widget.currency, widget.now);
    final total = cats.fold<int>(0, (a, c) => a + c.$2);
    // monochrome ramp
    Color shade(int i) => Color.lerp(p.text, p.faint, cats.length <= 1 ? 0 : i / (cats.length - 1))!;
    if (cats.isEmpty) {
      return const _Card(
        child: EmptyState(title: 'No expenses this month', subtitle: 'Your spending by category\nwill show up here.'),
      );
    }
    return _Card(
      child: Column(
        children: [
          SizedBox(
            height: 220,
            child: Stack(
              alignment: Alignment.center,
              children: [
                PieChart(
                  PieChartData(
                    sectionsSpace: 3,
                    centerSpaceRadius: 62,
                    startDegreeOffset: -90,
                    pieTouchData: PieTouchData(
                      touchCallback: (event, res) {
                        setState(() => _touched = res?.touchedSection?.touchedSectionIndex ?? -1);
                      },
                    ),
                    sections: [
                      for (var i = 0; i < cats.length; i++)
                        PieChartSectionData(value: cats[i].$2.toDouble(), color: shade(i), radius: i == _touched ? 42 : 34, showTitle: false),
                    ],
                  ),
                  duration: const Duration(milliseconds: 500),
                ),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      _touched >= 0 && _touched < cats.length ? cats[_touched].$1 : DateFormat('MMMM').format(widget.now),
                      style: TextStyle(color: p.muted, fontSize: 12.5),
                    ),
                    Text(
                      Money.format(_touched >= 0 && _touched < cats.length ? cats[_touched].$2 : total, widget.currency),
                      style: TextStyle(color: p.text, fontSize: 19, fontWeight: FontWeight.w800),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          for (var i = 0; i < cats.length; i++)
            FadeSlideIn(
              index: i,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 7),
                child: Row(
                  children: [
                    Container(
                      width: 10,
                      height: 10,
                      decoration: BoxDecoration(color: shade(i), borderRadius: BorderRadius.circular(3)),
                    ),
                    const SizedBox(width: 10),
                    Icon(categoryIcon(cats[i].$1), size: 17, color: p.muted),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        cats[i].$1,
                        style: TextStyle(color: p.text, fontWeight: FontWeight.w600),
                      ),
                    ),
                    Text('${(cats[i].$2 * 100 / total).round()}%', style: TextStyle(color: p.muted, fontSize: 12.5)),
                    const SizedBox(width: 12),
                    Text(
                      Money.format(cats[i].$2, widget.currency),
                      style: TextStyle(color: p.text, fontWeight: FontWeight.w700),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _PeopleView extends ConsumerWidget {
  const _PeopleView();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.pal;
    final people = ref.watch(peopleProvider).value ?? const <Person>[];
    final balances = ref.watch(balancesProvider);
    final cur = ref.watch(settingsProvider).currency;
    final list = people.where((x) => (balances[x.id] ?? 0) != 0).toList()..sort((a, b) => (balances[b.id] ?? 0).compareTo(balances[a.id] ?? 0));
    if (list.isEmpty) {
      return const _Card(
        child: EmptyState(title: 'Nobody owes anybody', subtitle: 'Lend or borrow to see balances per person.'),
      );
    }
    final maxAbs = list.fold<int>(1, (m, x) => math.max(m, (balances[x.id] ?? 0).abs()));
    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Balances by person', style: T.subhead(p.muted).copyWith(fontWeight: FontWeight.w500)),
          const SizedBox(height: 14),
          for (var i = 0; i < list.length; i++)
            Builder(
              builder: (_) {
                final b = balances[list[i].id] ?? 0;
                return FadeSlideIn(
                  index: i,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Row(
                      children: [
                        Avatar(name: list[i].name, size: 34),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      list[i].name,
                                      style: TextStyle(color: p.text, fontWeight: FontWeight.w600, fontSize: 13.5),
                                    ),
                                  ),
                                  Text(
                                    '${b > 0 ? 'owes you ' : 'you owe '}${Money.format(b, cur)}',
                                    style: TextStyle(color: b > 0 ? p.green : p.text, fontWeight: FontWeight.w700, fontSize: 12.5),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(5),
                                child: TweenAnimationBuilder<double>(
                                  tween: Tween(begin: 0, end: b.abs() / maxAbs),
                                  duration: Duration(milliseconds: 600 + 80 * i),
                                  curve: Curves.easeOutCubic,
                                  builder: (_, v, _) =>
                                      LinearProgressIndicator(value: v, minHeight: 8, backgroundColor: p.border, color: b > 0 ? p.green : p.text),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
        ],
      ),
    );
  }
}
