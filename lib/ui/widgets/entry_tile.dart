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
      'Food' => Icons.restaurant_rounded,
      'Chai' => Icons.coffee_rounded,
      'Transport' => Icons.directions_bus_rounded,
      'Fuel' => Icons.local_gas_station_rounded,
      'Bills' => Icons.receipt_long_rounded,
      'Rent' => Icons.home_rounded,
      'Shopping' => Icons.shopping_bag_rounded,
      'Mobile load' => Icons.phone_iphone_rounded,
      'Health' => Icons.favorite_rounded,
      'Education' => Icons.school_rounded,
      'Gift' => Icons.card_giftcard_rounded,
      'Salary' => Icons.work_rounded,
      'Freelance' => Icons.laptop_mac_rounded,
      'Business' => Icons.storefront_rounded,
      'Pocket money' => Icons.savings_rounded,
      'Loan' => Icons.handshake_rounded,
      'Travel' => Icons.flight_rounded,
      'Emergency' => Icons.medical_services_rounded,
      'Bill split' => Icons.call_split_rounded,
      _ => Icons.more_horiz_rounded,
    };

IconData kindIcon(EntryKind k) => switch (k) {
      EntryKind.expense => Icons.north_east_rounded,
      EntryKind.income => Icons.add_rounded,
      EntryKind.lent => Icons.call_made_rounded,
      EntryKind.borrowed => Icons.call_received_rounded,
      EntryKind.repaidToMe => Icons.south_west_rounded,
      EntryKind.repaidByMe => Icons.swap_horiz_rounded,
    };

/// One activity row: avatar or icon, title, "Lent · Food · 10:41pm", amount.
class EntryTile extends ConsumerWidget {
  const EntryTile({super.key, required this.entry, this.onTap, this.showDivider = true});
  final Entry entry;
  final VoidCallback? onTap;
  final bool showDivider;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.pal;
    final person = ref.watch(peopleByIdProvider)[entry.personId];
    final debt = ref.watch(debtStatesProvider)[entry.id];
    final time = DateFormat('h:mma').format(entry.date).toLowerCase();
    final title = person?.name ?? (entry.note.isNotEmpty ? entry.note : entry.category);
    final sub = [entry.kind.label, if (person != null || entry.note.isEmpty) entry.category else null, time].whereType<String>().join(' · ');
    final incoming = entry.kind.isIncoming;
    return Pressable(
      onTap: onTap,
      scale: 0.98,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(border: showDivider ? Border(bottom: BorderSide(color: p.border)) : null),
          child: Row(children: [
            if (person != null)
              Avatar(name: person.name, size: 46)
            else
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: p.border), color: p.card),
                child: Icon(entry.kind == EntryKind.expense ? categoryIcon(entry.category) : kindIcon(entry.kind), size: 20, color: p.text),
              ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w600, color: p.text)),
                const SizedBox(height: 3),
                Text(sub, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12.5, color: p.muted)),
              ]),
            ),
            const SizedBox(width: 8),
            Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
              Text(
                '${incoming ? '+' : ''}${Money.format(entry.amountMinor, entry.currency)}',
                style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700, color: incoming ? p.green : p.text),
              ),
              if (debt != null) ...[const SizedBox(height: 4), StatusTag(debt.status(DateTime.now()))],
            ]),
          ]),
        ),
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
