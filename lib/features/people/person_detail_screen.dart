import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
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
        toast(context, 'You and ${person.firstName} are all settled 🎉');
        return;
      }
      final net = balance.abs();
      open(balance >= 0 ? EntryKind.repaidToMe : EntryKind.repaidByMe, preset: plan.length > 1 ? net : plan.first.$2, plan: plan);
    }

    Future<void> remind() async {
      if (balance <= 0) {
        toast(context, '${person.firstName} doesn\'t owe you anything right now');
        return;
      }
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

    Future<void> menu() async {
      final choice = await showModalBottomSheet<String>(
        context: context,
        builder: (ctx) => SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              InsetGroup(
                children: [
                  GroupRow(
                    leading: Icon(CupertinoIcons.pencil, color: ctx.pal.text),
                    title: 'Edit Contact',
                    chevron: false,
                    onTap: () => Navigator.pop(ctx, 'edit'),
                  ),
                  GroupRow(
                    leading: Icon(CupertinoIcons.trash, color: ctx.pal.red),
                    title: 'Delete ${person.firstName}',
                    destructive: true,
                    chevron: false,
                    onTap: () => Navigator.pop(ctx, 'delete'),
                  ),
                ],
              ),
              const SizedBox(height: 12),
            ],
          ),
        ),
      );
      if (!context.mounted) return;
      if (choice == 'edit') {
        await showAddPersonSheet(context, ref, existing: person);
        return;
      }
      if (choice == 'delete') {
        final ok = await appleConfirm(
          context,
          title: 'Delete ${person.firstName}?',
          message: 'Their whole history will be removed too.',
          confirm: 'Delete',
          destructive: true,
        );
        if (ok) {
          await ref.read(ledgerProvider).deletePerson(person.id);
          if (context.mounted) Navigator.of(context).pop();
        }
      }
    }

    return Scaffold(
      body: LargeTitlePage(
        title: person.name,
        showBack: true,
        largeTitle: false,
        bottomPadding: 40,
        actions: [NavCircle(icon: CupertinoIcons.ellipsis, tooltip: 'More', onTap: menu)],
        slivers: [
          SliverToBoxAdapter(
            child: Column(
              children: [
                const SizedBox(height: 4),
                Avatar(name: person.name, size: 96, heroTag: 'person-${person.id}'),
                const SizedBox(height: 12),
                Text(person.name, textAlign: TextAlign.center, style: T.title1(p.text)),
                if (person.phone != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(person.phone!, style: T.subhead(p.muted)),
                  ),
                const SizedBox(height: 18),
                Text(balance > 0 ? '${person.firstName} owes you' : (balance < 0 ? 'You owe ${person.firstName}' : 'All settled'), style: T.subhead(p.muted)),
                const SizedBox(height: 2),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: RollingNumber(
                      Money.format(balance, cur),
                      key: const ValueKey('person-balance'),
                      style: T.money(balance > 0 ? p.green : p.text, 44, weight: FontWeight.w700),
                    ),
                  ),
                ),
                if (overdue > 0) ...[const SizedBox(height: 8), const StatusTag(DebtStatus.overdue)],
              ],
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 22, 16, 0),
              child: Row(
                children: [
                  _Action(icon: CupertinoIcons.arrow_up_right, label: 'Lend', onTap: () => open(EntryKind.lent)),
                  _Action(icon: CupertinoIcons.arrow_down_left, label: 'Borrow', onTap: () => open(EntryKind.borrowed)),
                  _Action(icon: CupertinoIcons.checkmark_seal, label: 'Settle up', onTap: settle),
                  _Action(icon: CupertinoIcons.bell, label: 'Remind', onTap: remind),
                ],
              ),
            ),
          ),
          if (debts.isNotEmpty) ...[
            const SliverToBoxAdapter(child: SectionTitle('Open')),
            SliverToBoxAdapter(
              child: InsetGroup(
                children: [
                  for (final d in debts)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 13, 16, 14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  d.theyOweMe ? 'You lent · ${d.entry.category}' : 'You borrowed · ${d.entry.category}',
                                  style: T.body(p.text).copyWith(fontWeight: FontWeight.w500),
                                ),
                              ),
                              StatusTag(d.status(now)),
                            ],
                          ),
                          const SizedBox(height: 3),
                          Text('${Money.format(d.remaining, cur)} left of ${Money.format(d.entry.amountMinor, cur)}', style: T.footnote(p.muted)),
                          const SizedBox(height: 10),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(3),
                            child: TweenAnimationBuilder<double>(
                              tween: Tween(begin: 0, end: 1 - d.remaining / d.entry.amountMinor),
                              duration: const Duration(milliseconds: 900),
                              curve: Curves.easeOutCubic,
                              builder: (_, v, _) =>
                                  LinearProgressIndicator(value: v, minHeight: 5, backgroundColor: p.fill, color: d.theyOweMe ? p.green : p.text),
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ],
          SliverToBoxAdapter(child: SectionTitle('History', action: '${mine.length} entries')),
          SliverToBoxAdapter(
            child: mine.isEmpty
                ? InsetGroup(
                    children: [EmptyState(title: 'No history yet', subtitle: 'Lend or borrow with ${person.firstName} to start the ledger.')],
                  )
                : InsetGroup(
                    dividerIndent: 70,
                    children: [for (final e in mine) EntryTile(key: ValueKey(e.id), entry: e, onTap: () => showEntryDetail(context, ref, e))],
                  ),
          ),
        ],
      ),
    );
  }
}

/// Contacts-app style square action.
class _Action extends StatelessWidget {
  const _Action({required this.icon, required this.label, required this.onTap});
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: Tappable(
          onTap: onTap,
          semanticLabel: label,
          scale: 0.94,
          child: Container(
            height: 64,
            decoration: BoxDecoration(color: p.card, borderRadius: BorderRadius.circular(16)),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: 21, color: p.text),
                const SizedBox(height: 5),
                Text(label, style: T.caption(p.text).copyWith(fontWeight: FontWeight.w500)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
