import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../domain/notification_plan.dart';
import '../../services/notification_service.dart';
import '../../services/settings.dart';
import '../../ui/theme.dart';
import '../../ui/widgets/basics.dart';

/// Shows exactly what is scheduled right now (the same plan that is handed
/// to the OS), with a lock-screen style preview of the next one.
class NotificationsPreviewScreen extends ConsumerWidget {
  const NotificationsPreviewScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.pal;
    final entries = ref.watch(entriesProvider).value ?? const [];
    final names = ref.watch(namesProvider);
    final s = ref.watch(settingsProvider);
    final now = DateTime.now();
    final plan = [
      ...planRoasts(now: now, rotation: s.roastRotation, prefs: s.notificationPrefs),
      ...planDebtReminders(entries: entries, names: names, now: now, prefs: s.notificationPrefs),
    ]..sort((a, b) => a.when.compareTo(b.when));
    final next = plan.isEmpty ? null : plan.first;
    final firstDebt = plan.where((n) => n.kind != NotificationKind.roast).firstOrNull;
    return Scaffold(
      body: LargeTitlePage(
        title: 'Notifications',
        showBack: true,
        bottomPadding: 40,
        slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 0),
              child: Container(
                padding: const EdgeInsets.fromLTRB(14, 26, 14, 16),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(30),
                  gradient: const LinearGradient(colors: [Color(0xFF3A3A40), Color(0xFF121214)], begin: Alignment.topCenter, end: Alignment.bottomCenter),
                ),
                child: Column(
                  children: [
                    Text(DateFormat('EEEE d MMMM').format(now), style: T.subhead(Colors.white70).copyWith(fontWeight: FontWeight.w600)),
                    Text(
                      DateFormat('h:mm').format(now),
                      style: const TextStyle(
                        fontFamily: fontFamily,
                        color: Colors.white,
                        fontSize: 72,
                        fontWeight: FontWeight.w600,
                        height: 1.05,
                        letterSpacing: -2,
                      ),
                    ),
                    const SizedBox(height: 18),
                    if (firstDebt != null) FadeSlideIn(index: 1, child: _Banner(n: firstDebt)),
                    if (next != null && next != firstDebt) ...[const SizedBox(height: 8), FadeSlideIn(index: 2, child: _Banner(n: next))],
                    if (next == null) Text('Nothing scheduled', style: T.subhead(Colors.white54)),
                  ],
                ),
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(32, 8, 32, 0),
              child: Text(
                'A preview of what is scheduled. Real notifications arrive on your Lock Screen.',
                textAlign: TextAlign.center,
                style: T.footnote(p.muted),
              ),
            ),
          ),
          if (NotificationService.supported)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
                child: AppleButton(label: 'Send a Test Notification', kind: ButtonKind.tinted, onTap: () => ref.read(notificationServiceProvider).showTest()),
              ),
            ),
          SliverToBoxAdapter(child: GroupHeader('Scheduled (${plan.length})')),
          SliverToBoxAdapter(
            child: plan.isEmpty
                ? InsetGroup(
                    children: [GroupRow(title: s.notifications ? 'No dues coming up and roasts are off.' : 'Notifications are turned off in Settings.')],
                  )
                : InsetGroup(
                    dividerIndent: 54,
                    children: [
                      for (final n in plan)
                        GroupRow(
                          leading: Icon(_icon(n.kind), color: n.kind == NotificationKind.overdue ? p.red : p.text, size: 22),
                          title: n.body,
                          titleStyle: T.subhead(p.text).copyWith(fontWeight: FontWeight.w500),
                          titleLines: 3,
                          subtitle: '${_kindLabel(n.kind)} · ${DateFormat('EEE d MMM, h:mm a').format(n.when)}',
                        ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  static IconData _icon(NotificationKind k) => switch (k) {
    NotificationKind.dueSoon => CupertinoIcons.calendar,
    NotificationKind.dueToday => CupertinoIcons.calendar_today,
    NotificationKind.overdue => CupertinoIcons.exclamationmark_circle,
    NotificationKind.roast => CupertinoIcons.flame,
  };

  static String _kindLabel(NotificationKind k) => switch (k) {
    NotificationKind.dueSoon => 'Day before',
    NotificationKind.dueToday => 'Due day',
    NotificationKind.overdue => 'Overdue nudge',
    NotificationKind.roast => 'If you don\'t open the app',
  };
}

class _Banner extends StatelessWidget {
  const _Banner({required this.n});
  final PlannedNotification n;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(13),
    decoration: BoxDecoration(color: const Color(0x8C5A5A60), borderRadius: BorderRadius.circular(22)),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ClipRRect(borderRadius: BorderRadius.circular(8), child: Image.asset('assets/brand/icon.png', width: 36, height: 36)),
        const SizedBox(width: 11),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      n.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 13.5),
                    ),
                  ),
                  Text(_rel(n.when), style: const TextStyle(color: Colors.white54, fontSize: 11.5)),
                ],
              ),
              const SizedBox(height: 2),
              Text(n.body, style: const TextStyle(color: Colors.white, fontSize: 13.5, height: 1.3)),
            ],
          ),
        ),
      ],
    ),
  );

  static String _rel(DateTime t) {
    final d = t.difference(DateTime.now());
    if (d.inDays >= 1) return 'in ${d.inDays}d';
    if (d.inHours >= 1) return 'in ${d.inHours}h';
    return 'now';
  }
}
