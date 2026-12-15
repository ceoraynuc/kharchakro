import 'package:flutter_test/flutter_test.dart';
import 'package:kharchakro/domain/balances.dart';
import 'package:kharchakro/domain/models.dart';

int _n = 0;
Entry e(EntryKind k, int rupees, {String? p, DateTime? date, DateTime? due, String cur = 'PKR', Recurrence r = Recurrence.none, String cat = 'Loan'}) {
  final d = date ?? DateTime(2026, 12, 1, 10, _n);
  return Entry(
    id: 'e${_n++}',
    kind: k,
    personId: p,
    amountMinor: rupees * 100,
    currency: cur,
    category: cat,
    date: d,
    dueDate: due,
    recurrence: r,
    createdAt: d,
  );
}

void main() {
  final now = DateTime(2026, 12, 8, 12);

  group('person balances', () {
    test('lend, borrow and repayments net out per person', () {
      final entries = [
        e(EntryKind.lent, 5000, p: 'ali'),
        e(EntryKind.repaidToMe, 2000, p: 'ali'),
        e(EntryKind.borrowed, 3000, p: 'sara'),
        e(EntryKind.repaidByMe, 1000, p: 'sara'),
        e(EntryKind.expense, 999), // no person -> ignored
      ];
      final b = personBalances(entries);
      expect(b['ali']!['PKR'], 300000); // owes me 3,000
      expect(b['sara']!['PKR'], -200000); // I owe 2,000
      expect(b.keys, unorderedEquals(['ali', 'sara']));
    });

    test('currencies are kept apart', () {
      final b = personBalances([e(EntryKind.lent, 100, p: 'ali'), e(EntryKind.lent, 10, p: 'ali', cur: 'USD')]);
      expect(b['ali'], {'PKR': 10000, 'USD': 1000});
    });

    test('overpayment flips the direction', () {
      expect(balanceWith([e(EntryKind.lent, 1000, p: 'ali'), e(EntryKind.repaidToMe, 1500, p: 'ali')], 'ali', 'PKR'), -50000);
    });
  });

  group('totals', () {
    test('wallet, you will get, you owe and month spend', () {
      final entries = [
        e(EntryKind.income, 50000, date: DateTime(2026, 12, 1)),
        e(EntryKind.expense, 2000, date: DateTime(2026, 12, 2)),
        e(EntryKind.expense, 9000, date: DateTime(2026, 11, 20)), // last month
        e(EntryKind.lent, 5000, p: 'ali'),
        e(EntryKind.borrowed, 3000, p: 'sara'),
        e(EntryKind.repaidToMe, 1000, p: 'ali'),
      ];
      final t = computeTotals(entries, 'PKR', now);
      // 50000 - 2000 - 9000 - 5000 + 3000 + 1000
      expect(t.wallet, 3800000);
      expect(t.toGet, 400000);
      expect(t.toOwe, 300000);
      expect(t.spentThisMonth, 200000);
      expect(t.earnedThisMonth, 5000000);
      expect(t.net, 3800000 + 400000 - 300000);
    });

    test('other currencies do not leak into totals', () {
      final t = computeTotals([e(EntryKind.expense, 10, cur: 'USD')], 'PKR', now);
      expect(t.wallet, 0);
    });
  });

  group('debt states (FIFO repayment)', () {
    test('partial and full repayments are applied oldest first', () {
      final first = e(EntryKind.lent, 1000, p: 'ali', date: DateTime(2026, 11, 1));
      final second = e(EntryKind.lent, 2000, p: 'ali', date: DateTime(2026, 11, 5));
      final pay = e(EntryKind.repaidToMe, 1500, p: 'ali', date: DateTime(2026, 11, 10));
      final states = {
        for (final d in debtStates([second, pay, first])) d.entry.id: d,
      };
      expect(states[first.id]!.remaining, 0);
      expect(states[first.id]!.status(now), DebtStatus.paid);
      expect(states[second.id]!.remaining, 150000);
      expect(states[second.id]!.status(now), DebtStatus.partial);
    });

    test('directions are independent', () {
      final lent = e(EntryKind.lent, 1000, p: 'ali');
      final borrowed = e(EntryKind.borrowed, 500, p: 'ali');
      final iPaid = e(EntryKind.repaidByMe, 500, p: 'ali');
      final s = {
        for (final d in debtStates([lent, borrowed, iPaid])) d.entry.id: d,
      };
      expect(s[lent.id]!.remaining, 100000);
      expect(s[borrowed.id]!.remaining, 0);
    });

    test('advance payment is applied to a later debt', () {
      final pay = e(EntryKind.repaidToMe, 500, p: 'ali', date: DateTime(2026, 11, 1));
      final lent = e(EntryKind.lent, 800, p: 'ali', date: DateTime(2026, 11, 2));
      expect(debtStates([pay, lent]).single.remaining, 30000);
    });

    test('overdue only after the due day has passed', () {
      final dueToday = e(EntryKind.lent, 100, p: 'a', due: DateTime(2026, 12, 8));
      final dueYesterday = e(EntryKind.lent, 100, p: 'b', due: DateTime(2026, 12, 7));
      final s = {
        for (final d in debtStates([dueToday, dueYesterday])) d.entry.id: d,
      };
      expect(s[dueToday.id]!.status(now), DebtStatus.pending);
      expect(s[dueYesterday.id]!.status(now), DebtStatus.overdue);
      expect(s[dueYesterday.id]!.daysOverdue(now), 1);
    });
  });

  group('settle up', () {
    test('single direction settles the exact remaining amount', () {
      final entries = [e(EntryKind.lent, 5000, p: 'ali'), e(EntryKind.repaidToMe, 1200, p: 'ali')];
      expect(settleUpPlan(entries, 'ali', 'PKR'), [(EntryKind.repaidToMe, 380000)]);
    });

    test('both directions produce two repayments whose net equals the balance', () {
      final entries = [e(EntryKind.lent, 5000, p: 'ali'), e(EntryKind.borrowed, 2000, p: 'ali')];
      final plan = settleUpPlan(entries, 'ali', 'PKR');
      expect(plan, [(EntryKind.repaidToMe, 500000), (EntryKind.repaidByMe, 200000)]);
      final after = [
        ...entries,
        for (final (k, a) in plan)
          Entry(
            id: 'x$k',
            kind: k,
            personId: 'ali',
            amountMinor: a,
            currency: 'PKR',
            category: 'Loan',
            date: DateTime(2026, 12, 9),
            createdAt: DateTime(2026, 12, 9),
          ),
      ];
      expect(balanceWith(after, 'ali', 'PKR'), 0);
      expect(debtStates(after).every((d) => !d.isOpen), isTrue);
    });

    test('nothing to settle', () {
      expect(settleUpPlan([e(EntryKind.lent, 10, p: 'ali'), e(EntryKind.repaidToMe, 10, p: 'ali')], 'ali', 'PKR'), isEmpty);
    });
  });

  test('split evenly keeps every paisa', () {
    expect(splitEvenly(100000, 3), [33334, 33333, 33333]);
    expect(splitEvenly(100000, 3).reduce((a, b) => a + b), 100000);
    expect(splitEvenly(5, 0), isEmpty);
  });

  test('scheduled items list open dues and next recurring dates', () {
    final entries = [
      e(EntryKind.lent, 5000, p: 'ali', due: DateTime(2026, 12, 10)),
      e(EntryKind.lent, 100, p: 'ali', due: DateTime(2026, 12, 1), date: DateTime(2026, 11, 20)), // oldest
      e(EntryKind.repaidToMe, 100, p: 'ali', date: DateTime(2026, 12, 2)), // pays the older one
      e(EntryKind.expense, 25000, cat: 'Rent', r: Recurrence.monthly, date: DateTime(2026, 11, 3)),
    ];
    final items = scheduledItems(entries, {'ali': 'Ali'}, now);
    expect(items.length, 2);
    expect(items.first.title, 'Ali owes you');
    expect(items.first.amountMinor, 500000);
    expect(items.last.title, 'Rent');
    expect(items.last.date, DateTime(2027, 1, 3)); // next occurrence after today
  });

  test('monthly recurrence clamps to month end', () {
    expect(Recurrence.monthly.next(DateTime(2026, 1, 31)), DateTime(2026, 2, 28));
  });
}
