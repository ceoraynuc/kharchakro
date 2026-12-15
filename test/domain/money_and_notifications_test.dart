import 'package:flutter_test/flutter_test.dart';
import 'package:kharchakro/domain/models.dart';
import 'package:kharchakro/domain/money.dart';
import 'package:kharchakro/domain/notification_plan.dart';
import 'package:kharchakro/domain/reminder_message.dart';
import 'package:kharchakro/domain/roasts.dart';

Entry debt(String id, EntryKind k, int rupees, String person, {DateTime? due}) => Entry(
  id: id,
  kind: k,
  personId: person,
  amountMinor: rupees * 100,
  currency: 'PKR',
  category: 'Loan',
  date: DateTime(2026, 12, 1),
  dueDate: due,
  createdAt: DateTime(2026, 12, 1),
);

void main() {
  group('money', () {
    test('format', () {
      expect(Money.format(500000, 'PKR'), 'Rs 5,000');
      expect(Money.format(500050, 'PKR'), 'Rs 5,000.50');
      expect(Money.format(-1200, 'USD', forceDecimals: true), r'$ 12.00');
      expect(Money.format(-1200, 'USD', signed: true), r'−$ 12');
    });

    test('parse keypad text', () {
      expect(Money.parseMinor(''), 0);
      expect(Money.parseMinor('59'), 5900);
      expect(Money.parseMinor('12.5'), 1250);
      expect(Money.parseMinor('0.05'), 5);
    });

    test('keypad rules', () {
      var t = '';
      for (final k in ['0', '0', '5', '.', '2', '5', '9']) {
        t = Money.applyKey(t, k);
      }
      expect(t, '5.25'); // leading zeros collapse, max 2 decimals
      expect(Money.applyKey('5.25', 'back'), '5.2');
      expect(Money.applyKey('', '.'), '0.');
      expect(Money.applyKey('1.', '.'), '1.');
      expect(Money.applyKey('123456789', '1'), '123456789');
      expect(Money.display('1234567.5'), '1,234,567.5');
    });
  });

  group('debt reminders', () {
    final now = DateTime(2026, 12, 8, 12);

    test('day-before and due-day reminders for a future due date', () {
      final plan = planDebtReminders(
        entries: [debt('a', EntryKind.lent, 5000, 'ali', due: DateTime(2026, 12, 10))],
        names: {'ali': 'Ali'},
        now: now,
      );
      final due = plan.where((n) => n.kind != NotificationKind.overdue).toList();
      expect(due.map((n) => n.when), [DateTime(2026, 12, 9, 18), DateTime(2026, 12, 10, 9)]);
      expect(due.last.body, 'Ali owes you Rs 5,000 — due today');
      // overdue nudges are pre-scheduled for after the due date
      final overdue = plan.where((n) => n.kind == NotificationKind.overdue).map((n) => n.when).toList();
      expect(overdue.first, DateTime(2026, 12, 11, 19));
      expect(overdue.length, overdueNudgeDays.length);
    });

    test('I owe: wording flips', () {
      final plan = planDebtReminders(
        entries: [debt('a', EntryKind.borrowed, 2000, 'sara', due: DateTime(2026, 12, 9))],
        names: {'sara': 'Sara'},
        now: now,
      );
      expect(plan.first.body, 'You owe Sara Rs 2,000 — due tomorrow');
    });

    test('already overdue gets the future nudges only', () {
      final plan = planDebtReminders(
        entries: [debt('a', EntryKind.lent, 1000, 'ali', due: DateTime(2026, 12, 6))],
        names: {'ali': 'Ali'},
        now: now,
      );
      expect(plan.every((n) => n.kind == NotificationKind.overdue), isTrue);
      expect(plan.first.when, DateTime(2026, 12, 9, 19)); // due + 3 days
      expect(plan.first.body, contains('3 days overdue'));
    });

    test('long overdue gets one nudge tomorrow evening', () {
      final plan = planDebtReminders(
        entries: [debt('a', EntryKind.lent, 1000, 'ali', due: DateTime(2026, 9, 1))],
        names: {'ali': 'Ali'},
        now: now,
      );
      expect(plan.single.when, DateTime(2026, 12, 9, 19));
    });

    test('paid debts and disabled prefs schedule nothing', () {
      final paid = [
        debt('a', EntryKind.lent, 1000, 'ali', due: DateTime(2026, 12, 10)),
        Entry(
          id: 'b',
          kind: EntryKind.repaidToMe,
          personId: 'ali',
          amountMinor: 100000,
          currency: 'PKR',
          category: 'Loan',
          date: DateTime(2026, 12, 2),
          createdAt: DateTime(2026, 12, 2),
        ),
      ];
      expect(planDebtReminders(entries: paid, names: const {}, now: now), isEmpty);
      final open = [debt('a', EntryKind.lent, 1000, 'ali', due: DateTime(2026, 12, 10))];
      expect(planDebtReminders(entries: open, names: const {}, now: now, prefs: const NotificationPrefs(enabled: false)), isEmpty);
      expect(
        planDebtReminders(
          entries: open,
          names: const {},
          now: now,
          prefs: const NotificationPrefs(dueReminders: false),
        ).every((n) => n.kind == NotificationKind.overdue),
        isTrue,
      );
    });

    test('ids are unique and capped', () {
      final many = [for (var i = 0; i < 40; i++) debt('d$i', EntryKind.lent, 10, 'p', due: DateTime(2026, 12, 20))];
      final plan = planDebtReminders(entries: many, names: const {}, now: now);
      expect(plan.length, maxReminders);
      expect(plan.map((n) => n.id).toSet().length, plan.length);
      expect(plan.first.id, reminderIdBase);
    });
  });

  group('roasts', () {
    test('2, 4 and 7 days after opening, rotating lines', () {
      final now = DateTime(2026, 12, 8, 14, 30);
      final plan = planRoasts(now: now, rotation: 0);
      expect(plan.map((n) => n.when), [DateTime(2026, 12, 10, 14, 30), DateTime(2026, 12, 12, 14, 30), DateTime(2026, 12, 15, 14, 30)]);
      expect(plan.map((n) => n.body), roasts.take(3));
      expect(planRoasts(now: now, rotation: 3).first.body, roasts[3]);
      expect(planRoasts(now: now, rotation: roasts.length - 1)[1].body, roasts[0]); // wraps
    });

    test('never at night', () {
      final plan = planRoasts(now: DateTime(2026, 12, 8, 2, 15), rotation: 0);
      expect(plan.every((n) => n.when.hour == 19), isTrue);
    });

    test('"No roasts" turns them off', () {
      expect(planRoasts(now: DateTime(2026), rotation: 0, prefs: const NotificationPrefs(roasts: false)), isEmpty);
    });

    test('enough friendly variants, some in Roman Urdu', () {
      expect(roasts.length, greaterThanOrEqualTo(20));
      expect(roasts.where((r) => r.contains('Kharcha karte ho') || r.contains('hisaab') || r.contains('Udhaar')).length, greaterThanOrEqualTo(3));
    });
  });

  test('reminder message and WhatsApp number', () {
    final msg = reminderMessage(name: 'Ali Raza', amountMinor: 500000, currency: 'PKR', fromName: 'Rayyan');
    expect(msg, contains('Assalam o Alaikum Ali!'));
    expect(msg, contains('Rs 5,000'));
    expect(msg, endsWith('— Rayyan'));
    expect(whatsappNumber('0300-1234567'), '923001234567');
    expect(whatsappNumber('+92 300 1234567'), '923001234567');
    expect(whatsappNumber('123'), isNull);
  });
}
