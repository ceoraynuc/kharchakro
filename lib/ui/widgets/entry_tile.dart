import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../domain/models.dart';
import '../../domain/money.dart';
import '../theme.dart';
import 'avatar.dart';
import 'basics.dart';

IconData categoryIcon(String c) => switch (c) {
  'Food' => CupertinoIcons.cart,
  'Chai' => CupertinoIcons.flame,
  'Transport' => CupertinoIcons.bus,
  'Fuel' => CupertinoIcons.car_detailed,
  'Bills' => CupertinoIcons.bolt,
  'Rent' => CupertinoIcons.house,
  'Shopping' => CupertinoIcons.bag,
  'Mobile load' => CupertinoIcons.device_phone_portrait,
  'Health' => CupertinoIcons.heart,
  'Education' => CupertinoIcons.book,
  'Gift' => CupertinoIcons.gift,
  'Salary' => CupertinoIcons.briefcase,
  'Freelance' => CupertinoIcons.desktopcomputer,
  'Business' => CupertinoIcons.building_2_fill,
  'Pocket money' => CupertinoIcons.money_dollar_circle,
  'Loan' => CupertinoIcons.hand_raised,
  'Travel' => CupertinoIcons.airplane,
  'Emergency' => CupertinoIcons.bandage,
  'Bill split' => CupertinoIcons.divide_circle,
  _ => CupertinoIcons.ellipsis,
};

IconData kindIcon(EntryKind k) => switch (k) {
  EntryKind.expense => CupertinoIcons.arrow_up_right,
  EntryKind.income => CupertinoIcons.arrow_down_left,
  EntryKind.lent => CupertinoIcons.arrow_up_right_circle,
  EntryKind.borrowed => CupertinoIcons.arrow_down_left_circle,
  EntryKind.repaidToMe => CupertinoIcons.arrow_down_left,
  EntryKind.repaidByMe => CupertinoIcons.arrow_2_squarepath,
};

/// One activity row, designed to sit inside an [InsetGroup].
class EntryTile extends ConsumerWidget {
  const EntryTile({super.key, required this.entry, this.onTap, this.showDivider = false});
  final Entry entry;
  final VoidCallback? onTap;

  /// Kept for older call sites; dividers now come from [InsetGroup].
  final bool showDivider;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.pal;
    final person = ref.watch(peopleByIdProvider)[entry.personId];
    final debt = ref.watch(debtStatesProvider)[entry.id];
    final time = DateFormat('h:mm a').format(entry.date);
    final title = person?.name ?? (entry.note.isNotEmpty ? entry.note : entry.category);
    final sub = [entry.kind.label, if (person != null || entry.note.isEmpty) entry.category else null, time].whereType<String>().join(' · ');
    final incoming = entry.kind.isIncoming;
    return GroupRow(
      onTap: onTap,
      chevron: false,
      minHeight: 64,
      leading: person != null
          ? Avatar(name: person.name, size: 40)
          : RowIcon(entry.kind == EntryKind.expense ? categoryIcon(entry.category) : kindIcon(entry.kind), size: 40),
      title: title,
      titleStyle: T.body(p.text).copyWith(fontWeight: FontWeight.w500),
      subtitle: sub,
      trailing: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '${incoming ? '+' : ''}${Money.format(entry.amountMinor, entry.currency)}',
            style: T.money(incoming ? p.green : p.text, 16, weight: FontWeight.w600),
          ),
          if (debt != null) ...[const SizedBox(height: 4), StatusTag(debt.status(DateTime.now()))],
        ],
      ),
    );
  }
}

/// Groups entries into Today / Yesterday / weekday / date sections.
List<(String, List<Entry>)> groupByDay(List<Entry> entries, DateTime now) {
  final today = DateTime(now.year, now.month, now.day);
  final out = <(String, List<Entry>)>[];
  String label(DateTime d) {
    final day = DateTime(d.year, d.month, d.day);
    final diff = today.difference(day).inDays;
    if (diff == 0) return 'Today';
    if (diff == 1) return 'Yesterday';
    if (diff < 0) return DateFormat('EEE, d MMM').format(d);
    if (diff < 7) return DateFormat('EEEE').format(d);
    return DateFormat('d MMM yyyy').format(d);
  }

  for (final e in entries) {
    final l = label(e.date);
    if (out.isEmpty || out.last.$1 != l) {
      out.add((l, [e]));
    } else {
      out.last.$2.add(e);
    }
  }
  return out;
}
