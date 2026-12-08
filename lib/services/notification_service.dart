import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../domain/models.dart';
import '../domain/notification_plan.dart';
import '../domain/roasts.dart';
import 'settings.dart';

enum PermissionState { granted, denied, unsupported }

/// Offline scheduled notifications: due-date reminders, overdue nudges and
/// inactivity roasts. Everything is (re)planned from the ledger by the pure
/// functions in `domain/notification_plan.dart`.
class NotificationService {
  final _plugin = FlutterLocalNotificationsPlugin();
  bool _ready = false;
  bool _exact = false;

  /// Last plan sent to the OS (also shown on the in-app preview screen).
  List<PlannedNotification> lastPlan = const [];

  /// Tests set this to keep the OS plugin out of the way.
  static bool forceUnsupported = false;

  static bool get supported =>
      !forceUnsupported && !kIsWeb && (defaultTargetPlatform == TargetPlatform.android || defaultTargetPlatform == TargetPlatform.iOS);

  static const _channel = AndroidNotificationDetails(
    'reminders',
    'Reminders',
    channelDescription: 'Due dates, overdue nudges and the occasional roast',
    importance: Importance.high,
    priority: Priority.high,
    sound: RawResourceAndroidNotificationSound('reminder'),
  );
  static const _details = NotificationDetails(android: _channel, iOS: DarwinNotificationDetails());

  Future<void> init() async {
    if (!supported || _ready) return;
    tzdata.initializeTimeZones();
    try {
      final info = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(info.identifier));
    } catch (_) {
      tz.setLocalLocation(tz.getLocation('Asia/Karachi'));
    }
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        // Ask later, nicely, from our own explainer sheet.
        iOS: DarwinInitializationSettings(requestAlertPermission: false, requestBadgePermission: false, requestSoundPermission: false),
      ),
    );
    _ready = true;
  }

  /// Asks the OS for permission (Android 13+ POST_NOTIFICATIONS, iOS alert).
  /// Exact alarms are requested on Android 12+; if refused we fall back to
  /// inexact scheduling, which may fire a few minutes late.
  Future<PermissionState> requestPermission() async {
    if (!supported) return PermissionState.unsupported;
    await init();
    if (defaultTargetPlatform == TargetPlatform.android) {
      final android = _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
      final ok = await android?.requestNotificationsPermission() ?? false;
      var exact = await android?.canScheduleExactNotifications() ?? false;
      if (ok && !exact) {
        exact = await android?.requestExactAlarmsPermission() ?? false;
      }
      _exact = exact;
      return ok ? PermissionState.granted : PermissionState.denied;
    }
    final ios = _plugin.resolvePlatformSpecificImplementation<IOSFlutterLocalNotificationsPlugin>();
    final ok = await ios?.requestPermissions(alert: true, badge: true, sound: true) ?? false;
    return ok ? PermissionState.granted : PermissionState.denied;
  }

  /// Cancels everything we scheduled and schedules the fresh plan.
  Future<List<PlannedNotification>> reschedule({
    required List<Entry> entries,
    required Map<String, String> names,
    required AppSettings settings,
    DateTime? now,
  }) async {
    final t = now ?? DateTime.now();
    final plan = [
      ...planRoasts(now: t, rotation: settings.roastRotation, prefs: settings.notificationPrefs),
      ...planDebtReminders(entries: entries, names: names, now: t, prefs: settings.notificationPrefs),
    ];
    lastPlan = plan;
    if (!supported) return plan;
    await init();
    if (defaultTargetPlatform == TargetPlatform.android) {
      final android = _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
      _exact = await android?.canScheduleExactNotifications() ?? false;
    }
    await _plugin.cancelAll();
    for (final n in plan) {
      try {
        await _plugin.zonedSchedule(
          id: n.id,
          scheduledDate: tz.TZDateTime.from(n.when, tz.local),
          notificationDetails: _details,
          androidScheduleMode: _exact ? AndroidScheduleMode.exactAllowWhileIdle : AndroidScheduleMode.inexactAllowWhileIdle,
          title: n.title,
          body: n.body,
          payload: n.kind.name,
        );
      } catch (e) {
        debugPrint('Could not schedule ${n.id}: $e');
      }
    }
    return plan;
  }

  /// Fires a sample right now so the user can see what reminders look like.
  Future<void> showTest() async {
    if (!supported) return;
    await init();
    await _plugin.show(id: 999, title: 'Kharcha Kro', body: roasts.first, notificationDetails: _details);
  }
}

final notificationServiceProvider = Provider<NotificationService>((ref) => NotificationService());
