import 'models.dart';

/// Signed effect of an entry on what a person owes me (+ = they owe me).
int personEffect(Entry e) => switch (e.kind) {
  EntryKind.lent => e.amountMinor,
  EntryKind.repaidToMe => -e.amountMinor,
  EntryKind.borrowed => -e.amountMinor,
  EntryKind.repaidByMe => e.amountMinor,
  _ => 0,
};

/// Signed effect of an entry on cash in my pocket.
int walletEffect(Entry e) => e.kind.isIncoming ? e.amountMinor : -e.amountMinor;

class Totals {
  const Totals({required this.wallet, required this.toGet, required this.toOwe, required this.spentThisMonth, required this.earnedThisMonth});

  /// Cash in hand: income − expenses − lent + borrowed + received − repaid.
  final int wallet;

  /// What other people owe me (sum of positive person balances).
  final int toGet;

  /// What I owe other people (sum of negative person balances, as a positive number).
  final int toOwe;
  final int spentThisMonth;
  final int earnedThisMonth;

  /// Net worth here: cash + receivables − payables.
  int get net => wallet + toGet - toOwe;
}

/// personId -> currency -> balance (+ owes me, − I owe).
Map<String, Map<String, int>> personBalances(Iterable<Entry> entries) {
  final out = <String, Map<String, int>>{};
  for (final e in entries) {
    final pid = e.personId;
    if (pid == null || !e.kind.needsPerson) continue;
    final m = out.putIfAbsent(pid, () => <String, int>{});
    m[e.currency] = (m[e.currency] ?? 0) + personEffect(e);
  }
  return out;
}

int balanceWith(Iterable<Entry> entries, String personId, String currency) => personBalances(entries)[personId]?[currency] ?? 0;

Totals computeTotals(Iterable<Entry> entries, String currency, DateTime now) {
  var wallet = 0, spent = 0, earned = 0;
  final list = entries.where((e) => e.currency == currency).toList();
  for (final e in list) {
    wallet += walletEffect(e);
    if (e.date.year == now.year && e.date.month == now.month) {
      if (e.kind == EntryKind.expense) spent += e.amountMinor;
      if (e.kind == EntryKind.income) earned += e.amountMinor;
    }
  }
  var get = 0, owe = 0;
  for (final m in personBalances(list).values) {
    final b = m[currency] ?? 0;
    if (b > 0) get += b;
    if (b < 0) owe += -b;
  }
  return Totals(wallet: wallet, toGet: get, toOwe: owe, spentThisMonth: spent, earnedThisMonth: earned);
}

enum DebtStatus { pending, partial, overdue, paid }

/// A single lent/borrowed entry with how much of it is still unpaid.
class DebtState {
  const DebtState(this.entry, this.remaining);
  final Entry entry;
  final int remaining;

  bool get theyOweMe => entry.kind == EntryKind.lent;
  bool get isOpen => remaining > 0;

  DebtStatus status(DateTime now) {
    if (remaining <= 0) return DebtStatus.paid;
    final due = entry.dueDate;
    if (due != null && _day(due).isBefore(_day(now))) return DebtStatus.overdue;
    if (remaining < entry.amountMinor) return DebtStatus.partial;
    return DebtStatus.pending;
  }

  int daysOverdue(DateTime now) {
    final due = entry.dueDate;
    if (due == null) return 0;
    final d = _day(now).difference(_day(due)).inDays;
    return d > 0 ? d : 0;
  }
}

DateTime _day(DateTime d) => DateTime(d.year, d.month, d.day);

/// Splits repayments across debts oldest-first (FIFO), per person, currency
/// and direction, so each lent / borrowed entry knows its remaining amount.
List<DebtState> debtStates(Iterable<Entry> entries) {
  final sorted = entries.toList()
    ..sort((a, b) {
      final c = a.date.compareTo(b.date);
      return c != 0 ? c : a.createdAt.compareTo(b.createdAt);
    });
  final pools = <String, int>{}; // key -> repayment money not yet allocated
  final remaining = <String, int>{}; // debt id -> remaining
  final queues = <String, List<Entry>>{}; // key -> open debts oldest first

  String key(Entry e, bool lentSide) => '${e.personId}|${e.currency}|${lentSide ? 'L' : 'B'}';

  void allocate(String k) {
    final q = queues[k];
    if (q == null) return;
    var pool = pools[k] ?? 0;
    while (pool > 0 && q.isNotEmpty) {
      final d = q.first;
      final r = remaining[d.id]!;
      final pay = r < pool ? r : pool;
      remaining[d.id] = r - pay;
      pool -= pay;
      if (remaining[d.id] == 0) q.removeAt(0);
    }
    pools[k] = pool;
  }

  for (final e in sorted) {
    if (e.personId == null) continue;
    switch (e.kind) {
      case EntryKind.lent || EntryKind.borrowed:
        final k = key(e, e.kind == EntryKind.lent);
        remaining[e.id] = e.amountMinor;
        queues.putIfAbsent(k, () => []).add(e);
        allocate(k); // earlier unallocated repayments (advance payments) apply too
      case EntryKind.repaidToMe || EntryKind.repaidByMe:
        final k = key(e, e.kind == EntryKind.repaidToMe);
        pools[k] = (pools[k] ?? 0) + e.amountMinor;
        allocate(k);
      default:
        break;
    }
  }
  return [
    for (final e in sorted)
      if (e.kind.isDebt && e.personId != null) DebtState(e, remaining[e.id] ?? 0),
  ];
}

/// Entries that settle everything with a person in one go.
///
/// Returns up to two repayment drafts (one per direction) as
/// (kind, amountMinor). Both are needed when money flowed both ways so every
/// individual debt ends up marked paid.
List<(EntryKind, int)> settleUpPlan(Iterable<Entry> entries, String personId, String currency) {
  var get = 0, owe = 0;
  for (final d in debtStates(entries.where((e) => e.personId == personId && e.currency == currency))) {
    if (d.theyOweMe) {
      get += d.remaining;
    } else {
      owe += d.remaining;
    }
  }
  // Repayments beyond all debts (overpayment) are reflected in the net balance.
  final net = balanceWith(entries, personId, currency);
  if (get == 0 && owe == 0 && net != 0) {
    return [net > 0 ? (EntryKind.repaidToMe, net) : (EntryKind.repaidByMe, -net)];
  }
  return [if (get > 0) (EntryKind.repaidToMe, get), if (owe > 0) (EntryKind.repaidByMe, owe)];
}

/// Equal split of a bill in minor units; the first shares absorb the paisa remainder.
List<int> splitEvenly(int totalMinor, int ways) {
  if (ways <= 0) return const [];
  final base = totalMinor ~/ ways;
  final extra = totalMinor % ways;
  return [for (var i = 0; i < ways; i++) base + (i < extra ? 1 : 0)];
}

/// Upcoming items for the "Scheduled" card: open debts with a due date and
/// the next occurrence of recurring entries.
class ScheduledItem {
  const ScheduledItem({
    required this.date,
    required this.title,
    required this.subtitle,
    required this.amountMinor,
    required this.currency,
    this.entry,
    this.debt,
  });
  final DateTime date;
  final String title;
  final String subtitle;
  final int amountMinor;
  final String currency;
  final Entry? entry;
  final DebtState? debt;
}

List<ScheduledItem> scheduledItems(Iterable<Entry> entries, Map<String, String> names, DateTime now, {int limit = 6}) {
  final items = <ScheduledItem>[];
  for (final d in debtStates(entries)) {
    final due = d.entry.dueDate;
    if (!d.isOpen || due == null) continue;
    final who = names[d.entry.personId] ?? 'Someone';
    items.add(
      ScheduledItem(
        date: due,
        title: d.theyOweMe ? '$who owes you' : 'You owe $who',
        subtitle: '${d.entry.category} · ${d.status(now) == DebtStatus.overdue ? 'Overdue' : 'Due'}',
        amountMinor: d.remaining,
        currency: d.entry.currency,
        entry: d.entry,
        debt: d,
      ),
    );
  }
  // recurring: only the latest entry in each recurring series matters
  final seen = <String>{};
  final recurring = entries.where((e) => e.recurrence != Recurrence.none).toList()..sort((a, b) => b.date.compareTo(a.date));
  for (final e in recurring) {
    final k = '${e.kind.name}|${e.category}|${e.personId}|${e.amountMinor}';
    if (!seen.add(k)) continue;
    var next = e.recurrence.next(e.date);
    while (next.isBefore(_day(now))) {
      next = e.recurrence.next(next);
    }
    items.add(
      ScheduledItem(
        date: next,
        title: e.note.isNotEmpty ? e.note : e.category,
        subtitle: '${e.kind.label} · ${e.recurrence.label}',
        amountMinor: e.amountMinor,
        currency: e.currency,
        entry: e,
      ),
    );
  }
  items.sort((a, b) => a.date.compareTo(b.date));
  return items.take(limit).toList();
}
