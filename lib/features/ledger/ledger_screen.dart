import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../domain/balances.dart';
import '../../domain/models.dart';
import '../../domain/money.dart';
import '../../ui/routes.dart';
import '../../ui/theme.dart';
import '../../ui/widgets/avatar.dart';
import '../../ui/widgets/basics.dart';
import '../../ui/widgets/collapsing_header.dart';
import '../../ui/widgets/controls.dart';
import '../../ui/widgets/entry_tile.dart';
import '../entry/amount_entry_screen.dart';
import '../entry/entry_detail_sheet.dart';
import '../home/search_screen.dart';
import '../people/people_screen.dart';
import '../people/person_detail_screen.dart';
import '../people/person_sheets.dart';
import 'split_bill_screen.dart';

class LedgerScreen extends ConsumerStatefulWidget {
  const LedgerScreen({super.key});

  @override
  ConsumerState<LedgerScreen> createState() => _LedgerScreenState();
}

class _LedgerScreenState extends ConsumerState<LedgerScreen> {
  int _mode = 0; // 0 = Give (lend), 1 = Take (borrow)

  void _open(EntryKind k, {Person? person}) => Navigator.of(context).push(SlideUpRoute(AmountEntryScreen(kind: k, person: person)));

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final top = MediaQuery.paddingOf(context).top;
    final people = ref.watch(peopleProvider).value ?? const <Person>[];
    final entries = ref.watch(entriesProvider).value ?? const <Entry>[];
    final names = ref.watch(namesProvider);
    final now = DateTime.now();
    final scheduled = scheduledItems(entries, names, now);
    final groups = groupByDay(entries.take(80).toList(), now);
    final balances = ref.watch(balancesProvider);
    // People with open balances first, then the rest.
    final quick = [...people]..sort((a, b) => (balances[b.id] ?? 0).abs().compareTo((balances[a.id] ?? 0).abs()));

    return CustomScrollView(
      key: const PageStorageKey('ledger'),
      slivers: [
        SliverPersistentHeader(
          pinned: true,
          delegate: CollapsingHeader(
            min: top + 76,
            max: top + 262,
            builder: (context, t) => Padding(
              padding: EdgeInsets.fromLTRB(20, top + 14, 20, 0),
              child: Stack(clipBehavior: Clip.hardEdge, children: [
                Row(children: [
                  Expanded(child: Text('Ledger', style: TextStyle(color: p.onHeader, fontSize: 28, fontWeight: FontWeight.w700, letterSpacing: -0.6))),
                  // avatar stack appears as the header collapses
                  Opacity(
                    opacity: t,
                    child: SizedBox(
                      width: 22.0 * math.min(3, quick.length) + 14,
                      height: 34,
                      child: Stack(children: [
                        for (var i = 0; i < math.min(3, quick.length); i++)
                          Positioned(
                            left: i * 22.0,
                            child: Container(
                              decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: p.header, width: 2)),
                              child: Avatar(name: quick[i].name, size: 32),
                            ),
                          ),
                      ]),
                    ),
                  ),
                  const SizedBox(width: 8),
                  CircleIconButton(
                    icon: Icons.groups_2_outlined,
                    onDark: true,
                    tooltip: 'People',
                    onTap: () => Navigator.of(context).push(PushRoute(const PeopleScreen())),
                  ),
                ]),
                Positioned(
                  left: 0,
                  right: 0,
                  top: 62 - 30 * t,
                  child: Opacity(
                    opacity: (1 - t * 1.8).clamp(0.0, 1.0),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      SegmentedToggle(
                        labels: const ['Give', 'Take'],
                        icons: const [Icons.call_made_rounded, Icons.call_received_rounded],
                        index: _mode,
                        onChanged: (i) => setState(() => _mode = i),
                      ),
                      const SizedBox(height: 14),
                      AnimatedSwitcher(
                        duration: const Duration(milliseconds: 200),
                        child: Text(_mode == 0 ? 'Quick lend' : 'Quick borrow',
                            key: ValueKey(_mode), style: TextStyle(color: p.onHeaderMuted, fontSize: 12.5)),
                      ),
                      const SizedBox(height: 10),
                      SizedBox(
                        height: 86,
                        child: ListView(scrollDirection: Axis.horizontal, children: [
                          _QuickPerson(
                            label: 'New',
                            child: CustomPaint(painter: _DashedCircle(p.onHeaderMuted), child: Icon(Icons.add_rounded, color: p.onHeader)),
                            onTap: () async {
                              final person = await showAddPersonSheet(context, ref);
                              if (person != null) _open(_mode == 0 ? EntryKind.lent : EntryKind.borrowed, person: person);
                            },
                          ),
                          for (var i = 0; i < quick.length; i++)
                            FadeSlideIn(
                              index: i,
                              offset: 10,
                              child: _QuickPerson(
                                label: quick[i].firstName,
                                child: Avatar(name: quick[i].name, size: 54),
                                onTap: () => _open(_mode == 0 ? EntryKind.lent : EntryKind.borrowed, person: quick[i]),
                              ),
                            ),
                        ]),
                      ),
                    ]),
                  ),
                ),
              ]),
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 22, 14, 0),
            child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              RoundAction(icon: Icons.north_east_rounded, label: 'Add expense', onTap: () => _open(EntryKind.expense)),
              RoundAction(icon: Icons.call_made_rounded, label: 'Lend', onTap: () => _open(EntryKind.lent)),
              RoundAction(icon: Icons.call_received_rounded, label: 'Borrow', onTap: () => _open(EntryKind.borrowed)),
              RoundAction(icon: Icons.call_split_rounded, label: 'Split bill', onTap: () => Navigator.of(context).push(SlideUpRoute(const SplitBillScreen()))),
            ]),
          ),
        ),
        SliverToBoxAdapter(
          child: SectionHeader('Scheduled', action: 'People', onAction: () => Navigator.of(context).push(PushRoute(const PeopleScreen()))),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: scheduled.isEmpty
                ? Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(color: p.card, borderRadius: BorderRadius.circular(22), border: Border.all(color: p.border)),
                    child: Row(children: [
                      Icon(Icons.event_available_rounded, color: p.muted),
                      const SizedBox(width: 12),
                      Expanded(child: Text('No upcoming dues. Add a due date when you lend or borrow and we\'ll remind you.', style: TextStyle(color: p.muted, fontSize: 13, height: 1.35))),
                    ]),
                  )
                : Container(
                    decoration: BoxDecoration(color: p.card, borderRadius: BorderRadius.circular(22), border: Border.all(color: p.border)),
                    child: Column(children: [
                      for (var i = 0; i < scheduled.length; i++)
                        _ScheduledRow(
                          item: scheduled[i],
                          last: i == scheduled.length - 1,
                          now: now,
                          onTap: () {
                            final e = scheduled[i].entry;
                            final person = ref.read(peopleByIdProvider)[e?.personId];
                            if (person != null) {
                              Navigator.of(context).push(PushRoute(PersonDetailScreen(personId: person.id)));
                            } else if (e != null) {
                              _open(e.kind);
                            }
                          },
                        ),
                    ]),
                  ),
          ),
        ),
        SliverToBoxAdapter(
          child: SectionHeader('Activity', action: entries.isEmpty ? null : 'Search', onAction: () => Navigator.of(context).push(SlideUpRoute(const SearchScreen()))),
        ),
        if (entries.isEmpty)
          const SliverToBoxAdapter(child: EmptyState(title: 'No activity yet', subtitle: 'Lend, borrow or add an expense —\nit shows up here grouped by day.'))
        else
          for (final (label, list) in groups) ...[
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 6, 20, 0),
                child: Text(label, style: TextStyle(color: p.muted, fontSize: 13, fontWeight: FontWeight.w600)),
              ),
            ),
            SliverList.builder(
              itemCount: list.length,
              itemBuilder: (context, i) => FadeSlideIn(
                key: ValueKey(list[i].id),
                index: i,
                child: EntryTile(entry: list[i], showDivider: i != list.length - 1, onTap: () => showEntryDetail(context, ref, list[i])),
              ),
            ),
          ],
        const SliverToBoxAdapter(child: SizedBox(height: 120)),
      ],
    );
  }
}

class _QuickPerson extends StatelessWidget {
  const _QuickPerson({required this.label, required this.child, required this.onTap});
  final String label;
  final Widget child;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(right: 14),
        child: Pressable(
          onTap: onTap,
          semanticLabel: label,
          child: Column(children: [
            SizedBox(width: 54, height: 54, child: child),
            const SizedBox(height: 7),
            Text(label, style: TextStyle(color: context.pal.onHeader, fontSize: 12.5, fontWeight: FontWeight.w600)),
          ]),
        ),
      );
}

class _ScheduledRow extends StatelessWidget {
  const _ScheduledRow({required this.item, required this.last, required this.now, required this.onTap});
  final ScheduledItem item;
  final bool last;
  final DateTime now;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final today = DateTime(now.year, now.month, now.day);
    final d = DateTime(item.date.year, item.date.month, item.date.day);
    final days = d.difference(today).inDays;
    final when = days < 0
        ? '${-days} ${days == -1 ? 'day' : 'days'} late'
        : days == 0
            ? 'Today'
            : days == 1
                ? 'Tomorrow'
                : 'In $days days';
    return Pressable(
      onTap: onTap,
      scale: 0.98,
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 14),
        padding: const EdgeInsets.symmetric(vertical: 13),
        decoration: BoxDecoration(border: last ? null : Border(bottom: BorderSide(color: p.border))),
        child: Row(children: [
          DateBadge(item.date, alert: days < 0),
          const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(item.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: p.text, fontSize: 15, fontWeight: FontWeight.w600)),
              const SizedBox(height: 3),
              Text(item.subtitle, style: TextStyle(color: p.muted, fontSize: 12.5)),
            ]),
          ),
          Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Text(Money.format(item.amountMinor, item.currency), style: TextStyle(color: p.text, fontSize: 15, fontWeight: FontWeight.w700)),
            const SizedBox(height: 3),
            Text(when, style: TextStyle(color: days < 0 ? p.red : p.muted, fontSize: 12.5, fontWeight: days < 0 ? FontWeight.w700 : FontWeight.w400)),
          ]),
        ]),
      ),
    );
  }
}

class _DashedCircle extends CustomPainter {
  _DashedCircle(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4;
    final r = size.width / 2 - 1;
    const dashes = 22;
    for (var i = 0; i < dashes; i++) {
      final a = i * 2 * math.pi / dashes;
      canvas.drawArc(Rect.fromCircle(center: size.center(Offset.zero), radius: r), a, math.pi / dashes, false, paint);
    }
  }

  @override
  bool shouldRepaint(_DashedCircle old) => old.color != color;
}
