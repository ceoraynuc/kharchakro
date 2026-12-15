import 'dart:math' as math;

import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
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
    final people = ref.watch(peopleProvider).value ?? const <Person>[];
    final entries = ref.watch(entriesProvider).value ?? const <Entry>[];
    final names = ref.watch(namesProvider);
    final now = DateTime.now();
    final scheduled = scheduledItems(entries, names, now);
    final groups = groupByDay(entries.take(80).toList(), now);
    final balances = ref.watch(balancesProvider);
    final quick = [...people]..sort((a, b) => (balances[b.id] ?? 0).abs().compareTo((balances[a.id] ?? 0).abs()));

    return LargeTitlePage(
      title: 'Ledger',
      actions: [NavCircle(icon: CupertinoIcons.person_2, tooltip: 'People', onTap: () => Navigator.of(context).push(PushRoute(const PeopleScreen())))],
      titleTrailing: quick.isEmpty
          ? null
          : SizedBox(
              width: 20.0 * math.min(3, quick.length) + 14,
              height: 34,
              child: Stack(
                children: [
                  for (var i = math.min(3, quick.length) - 1; i >= 0; i--)
                    Positioned(
                      left: i * 20.0,
                      child: Container(
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: p.bg, width: 2),
                        ),
                        child: Avatar(name: quick[i].name, size: 30),
                      ),
                    ),
                ],
              ),
            ),
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 0),
            child: AppleSegmented(
              labels: const ['Give', 'Take'],
              icons: const [CupertinoIcons.arrow_up_right, CupertinoIcons.arrow_down_left],
              index: _mode,
              height: 40,
              onChanged: (i) => setState(() => _mode = i),
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 10),
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 200),
              child: Text(
                _mode == 0 ? 'Quick Lend' : 'Quick Borrow',
                key: ValueKey(_mode),
                style: T.footnote(p.muted).copyWith(fontWeight: FontWeight.w600),
              ),
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: SizedBox(
            height: 92,
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              scrollDirection: Axis.horizontal,
              children: [
                _QuickPerson(
                  label: 'New',
                  child: Container(
                    decoration: BoxDecoration(shape: BoxShape.circle, color: p.card),
                    child: Icon(CupertinoIcons.add, color: p.text, size: 24),
                  ),
                  onTap: () async {
                    final person = await showAddPersonSheet(context, ref);
                    if (person != null) _open(_mode == 0 ? EntryKind.lent : EntryKind.borrowed, person: person);
                  },
                ),
                for (var i = 0; i < quick.length; i++)
                  FadeSlideIn(
                    index: i,
                    offset: 8,
                    child: _QuickPerson(
                      label: quick[i].firstName,
                      child: Avatar(name: quick[i].name, size: 58),
                      onTap: () => _open(_mode == 0 ? EntryKind.lent : EntryKind.borrowed, person: quick[i]),
                    ),
                  ),
              ],
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(10, 14, 10, 0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                RoundAction(icon: CupertinoIcons.cart, label: 'Add expense', onTap: () => _open(EntryKind.expense)),
                RoundAction(icon: CupertinoIcons.arrow_up_right, label: 'Lend', onTap: () => _open(EntryKind.lent)),
                RoundAction(icon: CupertinoIcons.arrow_down_left, label: 'Borrow', onTap: () => _open(EntryKind.borrowed)),
                RoundAction(icon: CupertinoIcons.divide, label: 'Split bill', onTap: () => Navigator.of(context).push(SlideUpRoute(const SplitBillScreen()))),
              ],
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: SectionTitle('Scheduled', action: 'People', onAction: () => Navigator.of(context).push(PushRoute(const PeopleScreen()))),
        ),
        SliverToBoxAdapter(
          child: scheduled.isEmpty
              ? InsetGroup(
                  children: [
                    GroupRow(
                      leading: RowIcon(CupertinoIcons.calendar, size: 36),
                      title: 'No upcoming dues',
                      subtitle: 'Add a due date when you lend or borrow and you\'ll get a reminder.',
                    ),
                  ],
                )
              : InsetGroup(
                  dividerIndent: 76,
                  children: [
                    for (final item in scheduled)
                      _ScheduledRow(
                        item: item,
                        now: now,
                        onTap: () {
                          final e = item.entry;
                          final person = ref.read(peopleByIdProvider)[e?.personId];
                          if (person != null) {
                            Navigator.of(context).push(PushRoute(PersonDetailScreen(personId: person.id)));
                          } else if (e != null) {
                            _open(e.kind);
                          }
                        },
                      ),
                  ],
                ),
        ),
        SliverToBoxAdapter(
          child: SectionTitle(
            'Activity',
            action: entries.isEmpty ? null : 'Search',
            onAction: () => Navigator.of(context).push(SlideUpRoute(const SearchScreen())),
          ),
        ),
        if (entries.isEmpty)
          const SliverToBoxAdapter(
            child: InsetGroup(
              children: [EmptyState(title: 'No activity yet', subtitle: 'Lend, borrow or add an expense. It shows up here, grouped by day.')],
            ),
          )
        else
          for (final (label, list) in groups) ...[
            SliverToBoxAdapter(child: GroupHeader(label)),
            SliverToBoxAdapter(
              child: InsetGroup(
                dividerIndent: 70,
                children: [for (final e in list) EntryTile(key: ValueKey(e.id), entry: e, onTap: () => showEntryDetail(context, ref, e))],
              ),
            ),
          ],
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
    padding: const EdgeInsets.symmetric(horizontal: 6),
    child: Tappable(
      onTap: onTap,
      semanticLabel: label,
      scale: 0.9,
      child: SizedBox(
        width: 64,
        child: Column(
          children: [
            SizedBox(width: 58, height: 58, child: child),
            const SizedBox(height: 6),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: T.caption(context.pal.text).copyWith(fontWeight: FontWeight.w500),
            ),
          ],
        ),
      ),
    ),
  );
}

class _ScheduledRow extends StatelessWidget {
  const _ScheduledRow({required this.item, required this.now, required this.onTap});
  final ScheduledItem item;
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
    return GroupRow(
      onTap: onTap,
      chevron: false,
      minHeight: 68,
      leading: DateBadge(item.date, alert: days < 0),
      title: item.title,
      titleStyle: T.body(p.text).copyWith(fontWeight: FontWeight.w500),
      subtitle: item.subtitle,
      trailing: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(Money.format(item.amountMinor, item.currency), style: T.money(p.text, 16, weight: FontWeight.w600)),
          const SizedBox(height: 2),
          Text(when, style: T.footnote(days < 0 ? p.red : p.muted).copyWith(fontWeight: days < 0 ? FontWeight.w600 : FontWeight.w400)),
        ],
      ),
    );
  }
}
