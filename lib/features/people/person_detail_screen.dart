import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../app/providers.dart';
import '../../domain/balances.dart';
import '../../domain/models.dart';
import '../../domain/money.dart';
import '../../domain/reminder_message.dart';
import '../../services/settings.dart';
import '../../ui/routes.dart';
import '../../ui/theme.dart';
import '../../ui/widgets/avatar.dart';
import '../../ui/widgets/basics.dart';
import '../../ui/widgets/entry_tile.dart';
import '../../ui/widgets/rolling_number.dart';
import '../entry/amount_entry_screen.dart';
import '../entry/entry_detail_sheet.dart';
import 'person_sheets.dart';

class PersonDetailScreen extends ConsumerWidget {
  const PersonDetailScreen({super.key, required this.personId});
  final String personId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.pal;
    final person = ref.watch(peopleByIdProvider)[personId];
    if (person == null) return const Scaffold(body: SizedBox());
    final cur = ref.watch(settingsProvider).currency;
    final all = ref.watch(entriesProvider).value ?? const <Entry>[];
    final mine = all.where((e) => e.personId == personId).toList();
    final balance = balanceWith(all, personId, cur);
    final debts = debtStates(mine).where((d) => d.isOpen && d.entry.currency == cur).toList();
    final now = DateTime.now();
    final overdue = debts.where((d) => d.status(now) == DebtStatus.overdue).length;

    void open(EntryKind k, {int? preset, List<(EntryKind, int)>? plan}) =>
        Navigator.of(context).push(SlideUpRoute(AmountEntryScreen(kind: k, person: person, presetMinor: preset, settlePlan: plan)));

    void settle() {
      final plan = settleUpPlan(all, personId, cur);
      if (plan.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('You and ${person.firstName} are all settled 🎉')));
        return;
      }
      final net = balance.abs();
      open(balance >= 0 ? EntryKind.repaidToMe : EntryKind.repaidByMe, preset: plan.length > 1 ? net : plan.first.$2, plan: plan);
    }

    Future<void> remind() async {
      final user = ref.read(authProvider).value;
      final oldest = debts.where((d) => d.theyOweMe).firstOrNull;
      final msg = reminderMessage(name: person.name, amountMinor: balance, currency: cur, oldest: oldest, fromName: user?.firstName);
      final wa = whatsappNumber(person.phone);
      if (wa != null) {
        final ok = await launchUrl(Uri.parse('https://wa.me/$wa?text=${Uri.encodeComponent(msg)}'), mode: LaunchMode.externalApplication);
        if (ok) return;
      }
      await SharePlus.instance.share(ShareParams(text: msg, subject: 'A gentle reminder'));
    }

    return Scaffold(
      body: SafeArea(
        child: CustomScrollView(slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
              child: Row(children: [
                CircleIconButton(icon: Icons.chevron_left_rounded, tooltip: 'Back', onTap: () => Navigator.of(context).pop()),
                const Spacer(),
                PopupMenuButton<String>(
                  icon: Icon(Icons.more_horiz_rounded, color: p.text),
                  onSelected: (v) async {
                    if (v == 'edit') await showAddPersonSheet(context, ref, existing: person);
                    if (v == 'delete' && context.mounted) {
                      final ok = await showDialog<bool>(
                        context: context,
                        builder: (d) => AlertDialog(
                          title: Text('Delete ${person.firstName}?'),
                          content: const Text('Their whole history will be removed too.'),
                          actions: [
                            TextButton(onPressed: () => Navigator.pop(d, false), child: const Text('Cancel')),
                            TextButton(onPressed: () => Navigator.pop(d, true), child: Text('Delete', style: TextStyle(color: p.red))),
                          ],
                        ),
                      );
                      if (ok == true) {
                        await ref.read(ledgerProvider).deletePerson(person.id);
                        if (context.mounted) Navigator.of(context).pop();
                      }
                    }
                  },
                  itemBuilder: (_) => const [
                    PopupMenuItem(value: 'edit', child: Text('Edit')),
                    PopupMenuItem(value: 'delete', child: Text('Delete')),
                  ],
                ),
              ]),
            ),
          ),
          SliverToBoxAdapter(
            child: Column(children: [
              Avatar(name: person.name, size: 92, heroTag: 'person-${person.id}'),
              const SizedBox(height: 12),
              Text(person.name, style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: p.text)),
              if (person.phone != null) Text(person.phone!, style: TextStyle(color: p.muted, fontSize: 13)),
              const SizedBox(height: 18),
              Text(balance > 0 ? '${person.firstName} owes you' : (balance < 0 ? 'You owe ${person.firstName}' : 'All settled'),
                  style: TextStyle(color: p.muted, fontSize: 13.5)),
              const SizedBox(height: 2),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: RollingNumber(Money.format(balance, cur),
                      key: const ValueKey('person-balance'),
                      style: TextStyle(fontFamily: fontFamily, fontSize: 38, fontWeight: FontWeight.w800, color: balance > 0 ? p.green : p.text, letterSpacing: -1)),
                ),
              ),
              if (overdue > 0) ...[const SizedBox(height: 8), const StatusTag(DebtStatus.overdue)],
            ]),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 24, 14, 0),
              child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                RoundAction(icon: Icons.call_made_rounded, label: 'Lend', onTap: () => open(EntryKind.lent)),
                RoundAction(icon: Icons.call_received_rounded, label: 'Borrow', onTap: () => open(EntryKind.borrowed)),
                RoundAction(icon: Icons.handshake_outlined, label: 'Settle up', onTap: settle),
                RoundAction(icon: Icons.notifications_active_outlined, label: 'Remind', onTap: balance > 0 ? remind : () {
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('${person.firstName} doesn\'t owe you anything right now')));
                }),
              ]),
            ),
          ),
          if (debts.isNotEmpty) ...[
            const SliverToBoxAdapter(child: SectionHeader('Open')),
            SliverList.builder(
              itemCount: debts.length,
              itemBuilder: (_, i) {
                final d = debts[i];
                return Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
                  child: Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(color: p.card, borderRadius: BorderRadius.circular(18), border: Border.all(color: p.border)),
                    child: Row(children: [
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(d.theyOweMe ? 'You lent · ${d.entry.category}' : 'You borrowed · ${d.entry.category}',
                              style: TextStyle(color: p.text, fontWeight: FontWeight.w600)),
                          const SizedBox(height: 3),
                          Text('${Money.format(d.entry.amountMinor, cur)} total · ${Money.format(d.remaining, cur)} left',
                              style: TextStyle(color: p.muted, fontSize: 12.5)),
                          const SizedBox(height: 8),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(4),
                            child: TweenAnimationBuilder<double>(
                              tween: Tween(begin: 0, end: 1 - d.remaining / d.entry.amountMinor),
                              duration: const Duration(milliseconds: 800),
                              curve: Curves.easeOutCubic,
                              builder: (_, v, _) => LinearProgressIndicator(value: v, minHeight: 5, backgroundColor: p.border, color: p.text),
                            ),
                          ),
                        ]),
                      ),
                      const SizedBox(width: 12),
                      StatusTag(d.status(now)),
                    ]),
                  ),
                );
              },
            ),
          ],
          SliverToBoxAdapter(child: SectionHeader('History', action: '${mine.length} entries')),
          if (mine.isEmpty)
            SliverToBoxAdapter(child: EmptyState(title: 'No history yet', subtitle: 'Lend or borrow with ${person.firstName}\nto start the ledger.'))
          else
            SliverList.builder(
              itemCount: mine.length,
              itemBuilder: (_, i) => FadeSlideIn(index: i, child: EntryTile(entry: mine[i], showDivider: i != mine.length - 1, onTap: () => showEntryDetail(context, ref, mine[i]))),
            ),
          const SliverToBoxAdapter(child: SizedBox(height: 40)),
        ]),
      ),
    );
  }
}
