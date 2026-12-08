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
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
            child: Row(children: [
              CircleIconButton(icon: Icons.chevron_left_rounded, tooltip: 'Back', onTap: () => Navigator.of(context).pop()),
              const SizedBox(width: 10),
              Expanded(
                child: TextField(
                  autofocus: true,
                  onChanged: (v) => setState(() => _q = v),
                  decoration: InputDecoration(hintText: 'Search people, notes, categories…', prefixIcon: Icon(Icons.search_rounded, color: p.muted)),
                ),
              ),
            ]),
          ),
          Expanded(
            child: results.isEmpty
                ? EmptyState(title: 'No matches', subtitle: 'Try a name, a category like "Food",\nor an amount.')
                : ListView.builder(
                    itemCount: results.length,
                    itemBuilder: (_, i) => EntryTile(entry: results[i], onTap: () => showEntryDetail(context, ref, results[i])),
                  ),
          ),
        ]),
      ),
    );
  }
}
