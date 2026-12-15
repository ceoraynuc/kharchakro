import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoSearchTextField;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../ui/theme.dart';
import '../../ui/widgets/basics.dart';
import '../../ui/widgets/entry_tile.dart';
import '../entry/entry_detail_sheet.dart';

class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({super.key});

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  String _q = '';

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final names = ref.watch(namesProvider);
    final all = ref.watch(entriesProvider).value ?? const [];
    final q = _q.trim().toLowerCase();
    final results = q.isEmpty
        ? all.take(30).toList()
        : all.where((e) {
            final hay = [e.note, e.category, e.kind.label, names[e.personId] ?? '', e.place ?? '', e.method.label].join(' ').toLowerCase();
            return hay.contains(q) || (e.amountMinor ~/ 100).toString().contains(q);
          }).toList();
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 8, 10),
              child: Row(
                children: [
                  Expanded(
                    child: CupertinoSearchTextField(
                      autofocus: true,
                      placeholder: 'People, notes, categories',
                      onChanged: (v) => setState(() => _q = v),
                      style: T.body(p.text),
                      placeholderStyle: T.body(p.muted),
                      backgroundColor: p.fill,
                      borderRadius: BorderRadius.circular(18),
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
                    ),
                  ),
                  TextAction('Cancel', onTap: () => Navigator.of(context).pop()),
                  const SizedBox(width: 6),
                ],
              ),
            ),
            Expanded(
              child: results.isEmpty
                  ? const EmptyState(title: 'No Results', subtitle: 'Try a name, a category like "Food", or an amount.')
                  : ListView(
                      padding: const EdgeInsets.only(bottom: 40),
                      children: [
                        GroupHeader(q.isEmpty ? 'Recent' : '${results.length} results'),
                        InsetGroup(
                          dividerIndent: 70,
                          children: [for (final e in results) EntryTile(entry: e, onTap: () => showEntryDetail(context, ref, e))],
                        ),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
