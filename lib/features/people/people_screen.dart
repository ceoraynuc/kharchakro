import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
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
    final owesMe = sorted.where((x) => (balances[x.id] ?? 0) > 0).toList();
    final iOwe = sorted.where((x) => (balances[x.id] ?? 0) < 0).toList();
    final settled = sorted.where((x) => (balances[x.id] ?? 0) == 0).toList();

    Widget row(person) {
      final b = balances[person.id] ?? 0;
      return GroupRow(
        minHeight: 62,
        leading: Avatar(name: person.name, size: 40, heroTag: 'person-${person.id}'),
        title: person.name,
        titleStyle: T.body(p.text).copyWith(fontWeight: FontWeight.w500),
        subtitle: b > 0 ? 'Owes you' : (b < 0 ? 'You owe' : 'All settled'),
        trailing: Text(b == 0 ? '' : Money.format(b, cur), style: T.money(b > 0 ? p.green : p.text, 16)),
        chevron: true,
        onTap: () => Navigator.of(context).push(PushRoute(PersonDetailScreen(personId: person.id))),
      );
    }

    List<Widget> section(String title, List list) => [
      if (list.isNotEmpty) ...[
        SliverToBoxAdapter(child: GroupHeader(title)),
        SliverToBoxAdapter(child: InsetGroup(dividerIndent: 70, children: [for (final x in list) row(x)])),
      ],
    ];

    return Scaffold(
      body: LargeTitlePage(
        title: 'People',
        showBack: true,
        bottomPadding: 40,
        actions: [NavCircle(icon: CupertinoIcons.person_add, tooltip: 'Add person', onTap: () => showAddPersonSheet(context, ref))],
        slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 0),
              child: Row(
                children: [
                  Expanded(
                    child: _Total(label: 'Owe you', value: Money.format(totals.toGet, cur), color: p.green),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _Total(label: 'You owe', value: Money.format(totals.toOwe, cur), color: p.text),
                  ),
                ],
              ),
            ),
          ),
          if (sorted.isEmpty)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.only(top: 16),
                child: InsetGroup(
                  children: [
                    EmptyState(
                      title: 'No people yet',
                      subtitle: 'Add friends, family or colleagues you lend to or borrow from.',
                      action: 'Add Person',
                      onAction: () => showAddPersonSheet(context, ref),
                    ),
                  ],
                ),
              ),
            ),
          ...section('Owe you', owesMe),
          ...section('You owe', iOwe),
          ...section('Settled', settled),
        ],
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
      decoration: BoxDecoration(color: p.card, borderRadius: BorderRadius.circular(22)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: T.footnote(p.muted).copyWith(fontWeight: FontWeight.w500)),
          const SizedBox(height: 4),
          FittedBox(
            child: Text(value, style: T.money(color, 22, weight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }
}
