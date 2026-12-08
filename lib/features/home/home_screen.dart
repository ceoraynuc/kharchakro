import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../domain/models.dart';
import '../../domain/money.dart';
import '../../services/settings.dart';
import '../../ui/routes.dart';
import '../../ui/theme.dart';
import '../../ui/widgets/basics.dart';
import '../../ui/widgets/collapsing_header.dart';
import '../../ui/widgets/entry_tile.dart';
import '../../ui/widgets/rolling_number.dart';
import '../entry/amount_entry_screen.dart';
import '../entry/entry_detail_sheet.dart';
import '../ledger/split_bill_screen.dart';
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
    final recent = entries.take(8).toList();
    final top = MediaQuery.paddingOf(context).top;
    final net = totals.net;

    return CustomScrollView(
      key: const PageStorageKey('home'),
      slivers: [
        SliverPersistentHeader(
          pinned: true,
          delegate: CollapsingHeader(
            min: top + 76,
            max: top + 432,
            builder: (context, t) => Padding(
              padding: EdgeInsets.fromLTRB(20, top + 14, 20, 18),
              child: Stack(
                children: [
                  // greeting row
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Opacity(
                              opacity: (1 - t * 3).clamp(0.0, 1.0),
                              child: Text(greeting(DateTime.now()), style: TextStyle(color: p.onHeaderMuted, fontSize: 13)),
                            ),
                            Text(
                              'Hello ${user?.firstName ?? ''}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(color: p.onHeader, fontSize: 26, fontWeight: FontWeight.w700, letterSpacing: -0.6),
                            ),
                          ],
                        ),
                      ),
                      CircleIconButton(
                        icon: Icons.search_rounded,
                        onDark: true,
                        tooltip: 'Search',
                        onTap: () => Navigator.of(context).push(SlideUpRoute(const SearchScreen())),
                      ),
                      const SizedBox(width: 10),
                      CircleIconButton(icon: Icons.add_rounded, onDark: true, tooltip: 'Add', onTap: () => showQuickAdd(context)),
                    ],
                  ),
                  // balance + card, fading/sliding away on collapse
                  Positioned(
                    left: 0,
                    right: 0,
                    top: 74 - 40 * t,
                    child: Opacity(
                      opacity: (1 - t * 1.6).clamp(0.0, 1.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Net balance', style: TextStyle(color: p.onHeaderMuted, fontSize: 13)),
                          const SizedBox(height: 4),
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  '${net < 0 ? '−' : ''}${Currencies.of(cur).symbol} ',
                                  style: TextStyle(color: p.onHeader, fontSize: 34, fontWeight: FontWeight.w700),
                                ),
                                RollingNumber(
                                  Money.format(net, cur).split(' ').last,
                                  key: const ValueKey('net-balance'),
                                  style: TextStyle(color: p.onHeader, fontSize: 40, fontWeight: FontWeight.w700, letterSpacing: -1.2, fontFamily: fontFamily),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 16),
                          _BalanceCard(get: totals.toGet, owe: totals.toOwe, wallet: totals.wallet, spent: totals.spentThisMonth, currency: cur),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: SectionHeader('Recent activity', action: entries.isEmpty ? null : 'See all', onAction: onSeeAll),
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
            child: EmptyState(
              title: 'Nothing here yet',
              subtitle: 'Add your first expense or lend some money\nto a friend. It all stays on your phone.',
              action: 'Add expense',
              onAction: () => Navigator.of(context).push(SlideUpRoute(const AmountEntryScreen(kind: EntryKind.expense))),
            ),
          )
        else
          SliverList.builder(
            itemCount: recent.length,
            itemBuilder: (context, i) => FadeSlideIn(
              key: ValueKey(recent[i].id),
              index: i,
              child: EntryTile(entry: recent[i], showDivider: i != recent.length - 1, onTap: () => showEntryDetail(context, ref, recent[i])),
            ),
          ),
        const SliverToBoxAdapter(child: SizedBox(height: 120)),
      ],
    );
  }
}

class _BalanceCard extends StatelessWidget {
  const _BalanceCard({required this.get, required this.owe, required this.wallet, required this.spent, required this.currency});
  final int get, owe, wallet, spent;
  final String currency;

  @override
  Widget build(BuildContext context) {
    Widget half(String label, int v, IconData icon) => Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 15, color: const Color(0xFF3A3A3A)),
              const SizedBox(width: 4),
              Text(
                label,
                style: const TextStyle(color: Color(0xFF3A3A3A), fontSize: 12.5, fontWeight: FontWeight.w600),
              ),
            ],
          ),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: RollingNumber(
              Money.format(v, currency),
              style: const TextStyle(color: Color(0xFF111111), fontSize: 22, fontWeight: FontWeight.w800, fontFamily: fontFamily),
            ),
          ),
        ],
      ),
    );
    return Container(
      height: 196,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: const LinearGradient(colors: [Color(0xFFD9D7D3), Color(0xFFB9B6B1), Color(0xFFCFCCC8)], begin: Alignment.topLeft, end: Alignment.bottomRight),
      ),
      child: Stack(
        children: [
          Positioned(right: -6, top: -8, child: Icon(Icons.currency_exchange_rounded, size: 34, color: Colors.black.withValues(alpha: 0.55))),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  half("You'll get", get, Icons.south_west_rounded),
                  Container(width: 1, height: 44, color: Colors.black12),
                  const SizedBox(width: 14),
                  half('You owe', owe, Icons.north_east_rounded),
                ],
              ),
              const Spacer(),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('In wallet', style: TextStyle(color: Color(0xFF3A3A3A), fontSize: 12)),
                        Text(
                          '${wallet < 0 ? '−' : ''}${Money.format(wallet, currency)}',
                          style: const TextStyle(color: Color(0xFF111111), fontSize: 15, fontWeight: FontWeight.w700),
                        ),
                      ],
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      const Text('Spent this month', style: TextStyle(color: Color(0xFF3A3A3A), fontSize: 12)),
                      Text(
                        Money.format(spent, currency),
                        style: const TextStyle(color: Color(0xFF111111), fontSize: 15, fontWeight: FontWeight.w700),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 6),
              const Text(
                'KHARCHA KRO',
                style: TextStyle(color: Color(0xFF4A4A4A), fontSize: 11, fontWeight: FontWeight.w800, letterSpacing: 2.4),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// "+" sheet: every way to add money.
void showQuickAdd(BuildContext context) {
  showModalBottomSheet<void>(
    context: context,
    builder: (ctx) {
      final p = ctx.pal;
      Widget item(IconData icon, String title, String sub, VoidCallback go) => ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 22, vertical: 2),
        leading: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: p.border),
            color: p.card,
          ),
          child: Icon(icon, color: p.text, size: 20),
        ),
        title: Text(
          title,
          style: TextStyle(fontWeight: FontWeight.w700, color: p.text),
        ),
        subtitle: Text(sub, style: TextStyle(color: p.muted, fontSize: 12.5)),
        onTap: () {
          Navigator.of(ctx).pop();
          go();
        },
      );
      void open(EntryKind k) => Navigator.of(context).push(SlideUpRoute(AmountEntryScreen(kind: k)));
      return SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            item(Icons.north_east_rounded, 'Expense', 'Money you spent', () => open(EntryKind.expense)),
            item(Icons.add_rounded, 'Income', 'Salary, freelance, gifts', () => open(EntryKind.income)),
            item(Icons.call_made_rounded, 'Lend', 'You gave money to someone', () => open(EntryKind.lent)),
            item(Icons.call_received_rounded, 'Borrow', 'You took money from someone', () => open(EntryKind.borrowed)),
            item(Icons.call_split_rounded, 'Split bill', 'Share a bill with friends', () => Navigator.of(context).push(SlideUpRoute(const SplitBillScreen()))),
            const SizedBox(height: 10),
          ],
        ),
      );
    },
  );
}
