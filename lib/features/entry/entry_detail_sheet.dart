import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../app/providers.dart';
import '../../domain/models.dart';
import '../../domain/money.dart';
import '../../ui/theme.dart';
import '../../ui/widgets/avatar.dart';
import '../../ui/widgets/basics.dart';
import '../../ui/widgets/entry_tile.dart';

/// Wallet-style transaction detail with delete.
Future<void> showEntryDetail(BuildContext context, WidgetRef ref, Entry e) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (ctx) => Consumer(
      builder: (ctx, ref, _) {
        final p = ctx.pal;
        final person = ref.watch(peopleByIdProvider)[e.personId];
        final debt = ref.watch(debtStatesProvider)[e.id];
        final rows = <(String, String)>[
          ('Type', e.kind.label),
          ('Category', e.category),
          ('Paid with', e.method.label),
          ('Date', DateFormat('EEE d MMM yyyy, h:mm a').format(e.date)),
          if (e.place != null) ('Where', e.place!),
          if (e.dueDate != null) ('Due', DateFormat('d MMM yyyy').format(e.dueDate!)),
          if (debt != null) ('Still unpaid', Money.format(debt.remaining, e.currency)),
          if (e.recurrence != Recurrence.none) ('Repeats', e.recurrence.label),
          if (e.receiptPath != null) ('Receipt', 'Photo attached'),
        ];
        return ConstrainedBox(
          constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(ctx).height * 0.88),
          child: SingleChildScrollView(
            child: SafeArea(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (person != null)
                    Avatar(name: person.name, size: 64)
                  else
                    RowIcon(e.kind == EntryKind.expense ? categoryIcon(e.category) : kindIcon(e.kind), size: 64),
                  const SizedBox(height: 12),
                  Text(person?.name ?? (e.note.isNotEmpty ? e.note : e.category), style: T.headline(p.text)),
                  const SizedBox(height: 4),
                  Text(
                    '${e.kind.isIncoming ? '+' : ''}${Money.format(e.amountMinor, e.currency, forceDecimals: true)}',
                    style: T.money(e.kind.isIncoming ? p.green : p.text, 40, weight: FontWeight.w700),
                  ),
                  if (debt != null) ...[const SizedBox(height: 6), StatusTag(debt.status(DateTime.now()))],
                  if (e.note.isNotEmpty && person != null) ...[
                    const SizedBox(height: 6),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 32),
                      child: Text('“${e.note}”', textAlign: TextAlign.center, style: T.subhead(p.muted)),
                    ),
                  ],
                  const SizedBox(height: 18),
                  InsetGroup(
                    children: [for (final r in rows) GroupRow(title: r.$1, titleStyle: T.body(p.muted), value: r.$2, minHeight: 46)],
                  ),
                  if (e.latitude != null || (e.receiptPath != null && !kIsWeb)) ...[
                    const SizedBox(height: 14),
                    InsetGroup(
                      children: [
                        if (e.latitude != null)
                          GroupRow(
                            leading: Icon(CupertinoIcons.map, color: p.text, size: 21),
                            title: 'Open in Maps',
                            onTap: () => launchUrl(Uri.parse('https://maps.google.com/?q=${e.latitude},${e.longitude}'), mode: LaunchMode.externalApplication),
                          ),
                        if (e.receiptPath != null && !kIsWeb)
                          GroupRow(
                            leading: Icon(CupertinoIcons.doc_text, color: p.text, size: 21),
                            title: 'View Receipt',
                            onTap: () => launchUrl(Uri.file(e.receiptPath!)),
                          ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 14),
                  InsetGroup(
                    children: [
                      GroupRow(
                        title: 'Delete Transaction',
                        destructive: true,
                        chevron: false,
                        onTap: () async {
                          final ok = await appleConfirm(
                            ctx,
                            title: 'Delete this transaction?',
                            message: debt != null || e.kind.isRepayment
                                ? 'Balances with ${person?.name ?? 'this person'} will be recalculated.'
                                : 'This cannot be undone.',
                            confirm: 'Delete',
                            destructive: true,
                          );
                          if (ok) {
                            await ref.read(ledgerProvider).deleteEntry(e.id);
                            if (ctx.mounted) Navigator.of(ctx).pop();
                          }
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                ],
              ),
            ),
          ),
        );
      },
    ),
  );
}
