import 'balances.dart';
import 'models.dart';
import 'money.dart';
import 'roasts.dart';

enum NotificationKind { dueSoon, dueToday, overdue, roast }

class PlannedNotification {
  const PlannedNotification({required this.id, required this.when, required this.title, required this.body, required this.kind});
  final int id;
  final DateTime when;
  final String title;
  final String body;
  final NotificationKind kind;

  @override
  String toString() => '#$id ${kind.name} @ $when: $title — $body';
}

class NotificationPrefs {
  const NotificationPrefs({this.enabled = true, this.dueReminders = true, this.overdueNudges = true, this.roasts = true});
  final bool enabled;
  final bool dueReminders;
  final bool overdueNudges;
  final bool roasts;
}

/// Notification ids: 1..9 roasts, 100+ debt reminders.
const roastIdBase = 1;
const reminderIdBase = 100;
const maxReminders = 60; // stay far below Android's 500 pending-alarm limit

/// Days after the due date on which an overdue nudge is sent.
const overdueNudgeDays = [1, 3, 7, 14, 30];

DateTime _at(DateTime day, int hour) => DateTime(day.year, day.month, day.day, hour);

/// Pure planner: turns the ledger into the list of notifications that should
/// be pending right now. The service cancels and re-schedules from this list
/// every time the app opens or data changes.
List<PlannedNotification> planDebtReminders({
  required Iterable<Entry> entries,
  required Map<String, String> names,
  required DateTime now,
  NotificationPrefs prefs = const NotificationPrefs(),
}) {
  if (!prefs.enabled) return const [];
  final out = <PlannedNotification>[];
  for (final d in debtStates(entries)) {
    final due = d.entry.dueDate;
    if (!d.isOpen || due == null) continue;
    final who = names[d.entry.personId] ?? 'Someone';
    final amt = Money.format(d.remaining, d.entry.currency);
    final mine = d.theyOweMe;

    if (prefs.dueReminders) {
      final before = _at(due.subtract(const Duration(days: 1)), 18);
      if (before.isAfter(now)) {
        out.add(
          PlannedNotification(
            id: 0,
            when: before,
            kind: NotificationKind.dueSoon,
            title: mine ? 'Due tomorrow' : 'Payment due tomorrow',
            body: mine ? '$who owes you $amt — due tomorrow' : 'You owe $who $amt — due tomorrow',
          ),
        );
      }
      final onDay = _at(due, 9);
      if (onDay.isAfter(now)) {
        out.add(
          PlannedNotification(
            id: 0,
            when: onDay,
            kind: NotificationKind.dueToday,
            title: mine ? 'Due today 📅' : 'Pay today 📅',
            body: mine ? '$who owes you $amt — due today' : 'You owe $who $amt — due today',
          ),
        );
      }
    }

    if (prefs.overdueNudges) {
      var added = false;
      for (final n in overdueNudgeDays) {
        final t = _at(due.add(Duration(days: n)), 19);
        if (!t.isAfter(now)) continue;
        added = true;
        out.add(_overdue(who, amt, n, mine, t));
      }
      // Long overdue: one gentle nudge tomorrow evening (re-planned on each open).
      if (!added && d.status(now) == DebtStatus.overdue) {
        final t = _at(now.add(const Duration(days: 1)), 19);
        out.add(_overdue(who, amt, d.daysOverdue(t), mine, t));
      }
    }
  }
  out.sort((a, b) => a.when.compareTo(b.when));
  final capped = out.take(maxReminders).toList();
  return [
    for (var i = 0; i < capped.length; i++)
      PlannedNotification(id: reminderIdBase + i, when: capped[i].when, title: capped[i].title, body: capped[i].body, kind: capped[i].kind),
  ];
}

PlannedNotification _overdue(String who, String amt, int days, bool mine, DateTime t) => PlannedNotification(
  id: 0,
  when: t,
  kind: NotificationKind.overdue,
  title: mine ? 'Still waiting on $who' : 'Overdue: you owe $who',
  body: mine
      ? "$who hasn't paid $amt yet ($days ${days == 1 ? 'day' : 'days'} overdue). Send a friendly reminder?"
      : 'You owe $who $amt — $days ${days == 1 ? 'day' : 'days'} past due. Clear it today?',
);

/// Roasts for 2, 4 and 7 days of not opening the app, starting at
/// [rotation] so each open shows fresh lines. Times are nudged into
/// 10:00–21:00 so nobody gets roasted at 3 AM.
List<PlannedNotification> planRoasts({required DateTime now, required int rotation, NotificationPrefs prefs = const NotificationPrefs()}) {
  if (!prefs.enabled || !prefs.roasts) return const [];
  return [
    for (var i = 0; i < roastDays.length; i++)
      PlannedNotification(
        id: roastIdBase + i,
        when: _friendlyTime(now.add(Duration(days: roastDays[i]))),
        title: 'Kharcha Kro',
        body: roasts[(rotation + i) % roasts.length],
        kind: NotificationKind.roast,
      ),
  ];
}

DateTime _friendlyTime(DateTime t) {
  if (t.hour < 10 || t.hour >= 21) return DateTime(t.year, t.month, t.day, 19, t.minute);
  return t;
}
