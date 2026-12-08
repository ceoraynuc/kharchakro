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
      body: SafeArea(
        child: ListView(padding: const EdgeInsets.fromLTRB(16, 10, 16, 40), children: [
          Row(children: [
            CircleIconButton(icon: Icons.chevron_left_rounded, tooltip: 'Back', onTap: () => Navigator.of(context).pop()),
            Expanded(child: Text('Notifications', textAlign: TextAlign.center, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: p.text))),
            const SizedBox(width: 44),
          ]),
          const SizedBox(height: 18),
          // Lock-screen style preview
          Container(
            padding: const EdgeInsets.fromLTRB(18, 26, 18, 20),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(28),
              gradient: const LinearGradient(colors: [Color(0xFF2B2B30), Color(0xFF0D0D0F)], begin: Alignment.topCenter, end: Alignment.bottomCenter),
            ),
            child: Column(children: [
              Text(DateFormat('EEEE, d MMMM').format(now), style: const TextStyle(color: Colors.white70, fontSize: 13, fontWeight: FontWeight.w600)),
              Text(DateFormat('h:mm').format(now), style: const TextStyle(color: Colors.white, fontSize: 56, fontWeight: FontWeight.w300, height: 1.1)),
              const SizedBox(height: 16),
              if (firstDebt != null) FadeSlideIn(index: 1, child: _Banner(n: firstDebt)),
              if (next != null && next != firstDebt) ...[const SizedBox(height: 8), FadeSlideIn(index: 2, child: _Banner(n: next))],
              if (next == null) const Text('Nothing scheduled', style: TextStyle(color: Colors.white54)),
            ]),
          ),
          const SizedBox(height: 8),
          Text('Preview of your scheduled notifications. Real ones arrive from your phone\'s notification centre.',
              textAlign: TextAlign.center, style: TextStyle(color: p.muted, fontSize: 12)),
          if (NotificationService.supported) ...[
            const SizedBox(height: 14),
            PillButton(label: 'Send a test notification', icon: Icons.notifications_active_outlined, inverted: true, onTap: () => ref.read(notificationServiceProvider).showTest()),
          ],
          SectionHeader('Scheduled (${plan.length})'),
          if (plan.isEmpty)
            Text(s.notifications ? 'No dues coming up and roasts are off.' : 'Notifications are turned off in Settings.', style: TextStyle(color: p.muted))
          else
            for (final n in plan)
              Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(color: p.card, borderRadius: BorderRadius.circular(18), border: Border.all(color: p.border)),
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Icon(_icon(n.kind), color: n.kind == NotificationKind.overdue ? p.red : p.text, size: 20),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(n.body, style: TextStyle(color: p.text, fontWeight: FontWeight.w600, fontSize: 13.5)),
                      const SizedBox(height: 4),
                      Text('${_kindLabel(n.kind)} · ${DateFormat('EEE d MMM, h:mm a').format(n.when)}', style: TextStyle(color: p.muted, fontSize: 12)),
                    ]),
                  ),
                ]),
              ),
        ]),
      ),
    );
  }

  static IconData _icon(NotificationKind k) => switch (k) {
        NotificationKind.dueSoon => Icons.event_rounded,
        NotificationKind.dueToday => Icons.today_rounded,
        NotificationKind.overdue => Icons.error_outline_rounded,
        NotificationKind.roast => Icons.local_fire_department_outlined,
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
        decoration: BoxDecoration(color: const Color(0xCC3A3A40), borderRadius: BorderRadius.circular(20)),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          ClipRRect(borderRadius: BorderRadius.circular(8), child: Image.asset('assets/brand/icon.png', width: 36, height: 36)),
          const SizedBox(width: 11),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Expanded(child: Text(n.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 13.5))),
                Text(_rel(n.when), style: const TextStyle(color: Colors.white54, fontSize: 11.5)),
              ]),
              const SizedBox(height: 2),
              Text(n.body, style: const TextStyle(color: Colors.white, fontSize: 13.5, height: 1.3)),
            ]),
          ),
        ]),
      );

  static String _rel(DateTime t) {
    final d = t.difference(DateTime.now());
    if (d.inDays >= 1) return 'in ${d.inDays}d';
    if (d.inHours >= 1) return 'in ${d.inHours}h';
    return 'now';
  }
}
