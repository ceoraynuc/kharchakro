import 'dart:math' as math;

import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../domain/models.dart';
import '../../domain/money.dart';
import '../../services/settings.dart';
import '../../ui/routes.dart';
import '../../ui/theme.dart';
import '../../ui/widgets/basics.dart';
import '../../ui/widgets/entry_tile.dart';
import '../../ui/widgets/rolling_number.dart';
import '../auth/auth_widgets.dart';
import '../entry/amount_entry_screen.dart';
import '../entry/entry_detail_sheet.dart';
import '../ledger/split_bill_screen.dart';
import '../people/people_screen.dart';
import 'search_screen.dart';

String greeting(DateTime now) {
  final h = now.hour;
  if (h < 5) return 'Up late';
  if (h < 12) return 'Good morning';
  if (h < 17) return 'Good afternoon';
  return 'Good evening';
}

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key, required this.onSeeAll});
  final VoidCallback onSeeAll;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.pal;
    final user = ref.watch(authProvider).value;
    final totals = ref.watch(totalsProvider);
    final cur = ref.watch(settingsProvider).currency;
    final entriesAsync = ref.watch(entriesProvider);
    final entries = entriesAsync.value ?? const <Entry>[];
    final recent = entries.take(6).toList();
    final now = DateTime.now();

    return LargeTitlePage(
      eyebrow: '${greeting(now)} · ${DateFormat('EEEE d MMMM').format(now)}',
      title: 'Hello ${user?.firstName ?? ''}',
      actions: [
        NavCircle(icon: CupertinoIcons.search, tooltip: 'Search', onTap: () => Navigator.of(context).push(SlideUpRoute(const SearchScreen()))),
        NavCircle(icon: CupertinoIcons.add, tooltip: 'Add', filled: true, onTap: () => showQuickAdd(context)),
      ],
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 0),
            child: FadeSlideIn(
              child: _BalanceCard(net: totals.net, wallet: totals.wallet, spent: totals.spentThisMonth, currency: cur),
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: Row(
              children: [
                Expanded(
                  child: FadeSlideIn(
                    index: 1,
                    child: _SummaryTile(
                      label: "You'll get",
                      value: totals.toGet,
                      currency: cur,
                      icon: CupertinoIcons.arrow_down_left,
                      color: p.green,
                      onTap: () => Navigator.of(context).push(PushRoute(const PeopleScreen())),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FadeSlideIn(
                    index: 2,
                    child: _SummaryTile(
                      label: 'You owe',
                      value: totals.toOwe,
                      currency: cur,
                      icon: CupertinoIcons.arrow_up_right,
                      color: p.text,
                      onTap: () => Navigator.of(context).push(PushRoute(const PeopleScreen())),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: SectionTitle('Recent Activity', action: entries.isEmpty ? null : 'See All', onAction: onSeeAll),
        ),
        if (entriesAsync.isLoading && entries.isEmpty)
          const SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.all(40),
              child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
            ),
          )
        else if (recent.isEmpty)
          SliverToBoxAdapter(
            child: InsetGroup(
              children: [
                EmptyState(
                  title: 'Nothing here yet',
                  subtitle: 'Add your first expense or lend some money to a friend. It all stays on your phone.',
                  action: 'Add Expense',
                  onAction: () => Navigator.of(context).push(SlideUpRoute(const AmountEntryScreen(kind: EntryKind.expense))),
                ),
              ],
            ),
          )
        else
          SliverToBoxAdapter(
            child: FadeSlideIn(
              index: 3,
              child: InsetGroup(
                dividerIndent: 70,
                children: [for (final e in recent) EntryTile(key: ValueKey(e.id), entry: e, onTap: () => showEntryDetail(context, ref, e))],
              ),
            ),
          ),
      ],
    );
  }
}

/// Apple Cash–style black card with a slow light sheen.
class _BalanceCard extends StatefulWidget {
  const _BalanceCard({required this.net, required this.wallet, required this.spent, required this.currency});
  final int net, wallet, spent;
  final String currency;

  @override
  State<_BalanceCard> createState() => _BalanceCardState();
}

class _BalanceCardState extends State<_BalanceCard> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(seconds: 7))..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final net = widget.net;
    final cur = widget.currency;
    const muted = Color(0x99EBEBF5);
    return AspectRatio(
      aspectRatio: 1.62,
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, child) {
          final a = _c.value * 2 * math.pi;
          return Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(26),
              color: const Color(0xFF0A0A0B),
              border: Border.all(color: const Color(0x1FFFFFFF), width: 0.6),
              gradient: LinearGradient(
                begin: Alignment(-1 + 0.3 * math.sin(a), -1),
                end: Alignment(1, 1 + 0.3 * math.cos(a)),
                colors: const [Color(0xFF2A2A2D), Color(0xFF0B0B0C), Color(0xFF151517), Color(0xFF050505)],
                stops: const [0, 0.42, 0.7, 1],
              ),
              boxShadow: const [BoxShadow(color: Color(0x33000000), blurRadius: 30, offset: Offset(0, 14))],
            ),
            foregroundDecoration: BoxDecoration(
              borderRadius: BorderRadius.circular(26),
              gradient: RadialGradient(
                center: Alignment(math.cos(a) * 0.9, -0.6 + math.sin(a) * 0.3),
                radius: 1.1,
                colors: const [Color(0x16FFFFFF), Color(0x00FFFFFF)],
              ),
            ),
            child: child,
          );
        },
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 20, 22, 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text('Net balance', style: T.subhead(muted).copyWith(fontWeight: FontWeight.w500)),
                  const Spacer(),
                  const KkLogo(size: 30),
                ],
              ),
              const Spacer(),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Text('${net < 0 ? '−' : ''}${Currencies.of(cur).symbol} ', style: T.money(Colors.white, 28, weight: FontWeight.w500)),
                    RollingNumber(
                      Money.format(net, cur).split(' ').last,
                      key: const ValueKey('net-balance'),
                      style: T.money(Colors.white, 44, weight: FontWeight.w700),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(child: _cardStat('In wallet', '${widget.wallet < 0 ? '−' : ''}${Money.format(widget.wallet, cur)}')),
                  Expanded(child: _cardStat('Spent this month', Money.format(widget.spent, cur))),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _cardStat(String label, String value) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(label, style: T.caption(const Color(0x99EBEBF5))),
      const SizedBox(height: 2),
      Text(
        value,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: T.money(Colors.white, 16, weight: FontWeight.w600),
      ),
    ],
  );
}

class _SummaryTile extends StatelessWidget {
  const _SummaryTile({required this.label, required this.value, required this.currency, required this.icon, required this.color, required this.onTap});
  final String label;
  final int value;
  final String currency;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Tappable(
      onTap: onTap,
      semanticLabel: '$label ${Money.format(value, currency)}',
      scale: 0.97,
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
        decoration: BoxDecoration(color: p.card, borderRadius: BorderRadius.circular(22)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 26,
                  height: 26,
                  decoration: BoxDecoration(shape: BoxShape.circle, color: color.withValues(alpha: 0.15)),
                  child: Icon(icon, size: 14, color: color),
                ),
                const Spacer(),
                Icon(CupertinoIcons.chevron_right, size: 13, color: p.faint),
              ],
            ),
            const SizedBox(height: 12),
            Text(label, style: T.footnote(p.muted).copyWith(fontWeight: FontWeight.w500)),
            const SizedBox(height: 2),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: RollingNumber(Money.format(value, currency), style: T.money(p.text, 22, weight: FontWeight.w700)),
            ),
          ],
        ),
      ),
    );
  }
}

/// "+" sheet: every way to add money (iOS action list).
void showQuickAdd(BuildContext context) {
  showModalBottomSheet<void>(
    context: context,
    builder: (ctx) {
      final p = ctx.pal;
      void open(EntryKind k) => Navigator.of(context).push(SlideUpRoute(AmountEntryScreen(kind: k)));
      Widget item(IconData icon, Color color, String title, String sub, VoidCallback go) => GroupRow(
        leading: IconBadge(icon, color: color, size: 32),
        title: title,
        subtitle: sub,
        onTap: () {
          Navigator.of(ctx).pop();
          go();
        },
      );
      return SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: Text('Add', style: T.title3(p.text)),
            ),
            InsetGroup(
              dividerIndent: 62,
              children: [
                item(CupertinoIcons.cart_fill, const Color(0xFF636366), 'Expense', 'Money you spent', () => open(EntryKind.expense)),
                item(CupertinoIcons.arrow_down_left, const Color(0xFF30B158), 'Income', 'Salary, freelance, gifts', () => open(EntryKind.income)),
              ],
            ),
            const SizedBox(height: 14),
            InsetGroup(
              dividerIndent: 62,
              children: [
                item(CupertinoIcons.arrow_up_right, const Color(0xFF1C1C1E), 'Lend', 'You gave money to someone', () => open(EntryKind.lent)),
                item(CupertinoIcons.arrow_down_left, const Color(0xFF48484A), 'Borrow', 'You took money from someone', () => open(EntryKind.borrowed)),
                item(
                  CupertinoIcons.divide,
                  const Color(0xFF8E8E93),
                  'Split Bill',
                  'Share a bill with friends',
                  () => Navigator.of(context).push(SlideUpRoute(const SplitBillScreen())),
                ),
              ],
            ),
            const SizedBox(height: 12),
          ],
        ),
      );
    },
  );
}
