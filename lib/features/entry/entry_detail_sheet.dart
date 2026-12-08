import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../app/providers.dart';
import '../../domain/models.dart';
import '../../domain/money.dart';
import '../../ui/theme.dart';
import '../../ui/widgets/basics.dart';
import '../../ui/widgets/entry_tile.dart';

/// Read-only details of one entry with delete.
Future<void> showEntryDetail(BuildContext context, WidgetRef ref, Entry e) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (ctx) => Consumer(builder: (ctx, ref, _) {
      final p = ctx.pal;
      final person = ref.watch(peopleByIdProvider)[e.personId];
      final debt = ref.watch(debtStatesProvider)[e.id];
      final rows = <(String, String)>[
        ('Type', e.kind.label),
        if (person != null) ('Person', person.name),
        ('Category', e.category),
        ('How', e.method.label),
        ('When', DateFormat('EEE d MMM yyyy, h:mm a').format(e.date)),
        if (e.place != null) ('Where', e.place!),
        if (e.dueDate != null) ('Due', DateFormat('d MMM yyyy').format(e.dueDate!)),
        if (debt != null) ('Still unpaid', Money.format(debt.remaining, e.currency)),
        if (e.recurrence != Recurrence.none) ('Repeats', e.recurrence.label),
        if (e.receiptPath != null) ('Receipt', 'Photo attached'),
        if (e.note.isNotEmpty) ('Note', e.note),
      ];
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: p.border), color: p.card),
                child: Icon(categoryIcon(e.category), color: p.text),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Text('${e.kind.isIncoming ? '+' : ''}${Money.format(e.amountMinor, e.currency, forceDecimals: true)}',
                    style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800, color: e.kind.isIncoming ? p.green : p.text, letterSpacing: -0.8)),
              ),
              if (debt != null) StatusTag(debt.status(DateTime.now())),
            ]),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              decoration: BoxDecoration(color: p.card, borderRadius: BorderRadius.circular(18), border: Border.all(color: p.border)),
              child: Column(children: [
                for (var i = 0; i < rows.length; i++)
                  Container(
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    decoration: BoxDecoration(border: i == rows.length - 1 ? null : Border(bottom: BorderSide(color: p.border))),
                    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(rows[i].$1, style: TextStyle(color: p.muted)),
                      const SizedBox(width: 16),
                      Expanded(child: Text(rows[i].$2, textAlign: TextAlign.right, style: TextStyle(color: p.text, fontWeight: FontWeight.w600))),
                    ]),
                  ),
              ]),
            ),
            if (e.latitude != null) ...[
              const SizedBox(height: 10),
              PillButton(
                label: 'Open location in Maps',
                icon: Icons.map_outlined,
                inverted: true,
                onTap: () => launchUrl(Uri.parse('https://maps.google.com/?q=${e.latitude},${e.longitude}'), mode: LaunchMode.externalApplication),
              ),
            ],
            if (e.receiptPath != null && !kIsWeb) ...[
              const SizedBox(height: 10),
              PillButton(label: 'View receipt', icon: Icons.receipt_long_outlined, inverted: true, onTap: () => launchUrl(Uri.file(e.receiptPath!))),
            ],
            const SizedBox(height: 12),
            PillButton(
              label: 'Delete entry',
              icon: Icons.delete_outline_rounded,
              inverted: true,
              onTap: () async {
                final ok = await showDialog<bool>(
                  context: ctx,
                  builder: (d) => AlertDialog(
                    title: const Text('Delete this entry?'),
                    content: Text(debt != null || e.kind.isRepayment ? 'Balances with ${person?.name ?? 'this person'} will be recalculated.' : 'This cannot be undone.'),
                    actions: [
                      TextButton(onPressed: () => Navigator.pop(d, false), child: const Text('Cancel')),
                      TextButton(onPressed: () => Navigator.pop(d, true), child: Text('Delete', style: TextStyle(color: p.red))),
                    ],
                  ),
                );
                if (ok == true) {
                  await ref.read(ledgerProvider).deleteEntry(e.id);
                  if (ctx.mounted) Navigator.of(ctx).pop();
                }
              },
            ),
          ]),
        ),
      );
    }),
  );
}
