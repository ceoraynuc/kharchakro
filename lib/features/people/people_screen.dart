import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../domain/money.dart';
import '../../services/settings.dart';
import '../../ui/routes.dart';
import '../../ui/theme.dart';
import '../../ui/widgets/avatar.dart';
import '../../ui/widgets/basics.dart';
import 'person_detail_screen.dart';
import 'person_sheets.dart';

class PeopleScreen extends ConsumerWidget {
  const PeopleScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.pal;
    final people = ref.watch(peopleProvider).value ?? const [];
    final balances = ref.watch(balancesProvider);
    final totals = ref.watch(totalsProvider);
    final cur = ref.watch(settingsProvider).currency;
    final sorted = [...people]..sort((a, b) => (balances[b.id] ?? 0).compareTo(balances[a.id] ?? 0));
    return Scaffold(
      body: SafeArea(
        child: CustomScrollView(slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
              child: Row(children: [
                CircleIconButton(icon: Icons.chevron_left_rounded, tooltip: 'Back', onTap: () => Navigator.of(context).pop()),
                Expanded(child: Text('People', textAlign: TextAlign.center, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: p.text))),
                CircleIconButton(icon: Icons.person_add_alt_1_rounded, tooltip: 'Add person', onTap: () => showAddPersonSheet(context, ref)),
              ]),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 6),
              child: Row(children: [
                Expanded(child: _Total(label: 'Owe you', value: Money.format(totals.toGet, cur), color: p.green)),
                const SizedBox(width: 12),
                Expanded(child: _Total(label: 'You owe', value: Money.format(totals.toOwe, cur), color: p.text)),
              ]),
            ),
          ),
          if (sorted.isEmpty)
            SliverToBoxAdapter(
              child: EmptyState(
                title: 'No people yet',
                subtitle: 'Add friends, family or colleagues\nyou lend to or borrow from.',
                action: 'Add person',
                onAction: () => showAddPersonSheet(context, ref),
              ),
            )
          else
            SliverList.builder(
              itemCount: sorted.length,
              itemBuilder: (context, i) {
                final person = sorted[i];
                final b = balances[person.id] ?? 0;
                return FadeSlideIn(
                  index: i,
                  child: Pressable(
                    scale: 0.98,
                    onTap: () => Navigator.of(context).push(PushRoute(PersonDetailScreen(personId: person.id))),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                      child: Row(children: [
                        Avatar(name: person.name, size: 50, heroTag: 'person-${person.id}'),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text(person.name, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: p.text)),
                            const SizedBox(height: 2),
                            Text(b > 0 ? 'Owes you' : (b < 0 ? 'You owe' : 'All settled'), style: TextStyle(fontSize: 12.5, color: p.muted)),
                          ]),
                        ),
                        Text(b == 0 ? '—' : Money.format(b, cur),
                            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: b > 0 ? p.green : (b < 0 ? p.text : p.muted))),
                      ]),
                    ),
                  ),
                );
              },
            ),
          const SliverToBoxAdapter(child: SizedBox(height: 40)),
        ]),
      ),
    );
  }
}

class _Total extends StatelessWidget {
  const _Total({required this.label, required this.value, required this.color});
  final String label, value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: p.card, borderRadius: BorderRadius.circular(20), border: Border.all(color: p.border)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label, style: TextStyle(color: p.muted, fontSize: 12.5)),
        const SizedBox(height: 4),
        FittedBox(child: Text(value, style: TextStyle(color: color, fontSize: 20, fontWeight: FontWeight.w800))),
      ]),
    );
  }
}
