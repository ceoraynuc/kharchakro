import 'models.dart';

class MonthTotal {
  const MonthTotal(this.month, this.spent, this.earned);
  final DateTime month;
  final int spent;
  final int earned;
}

/// Spent (expenses) and earned (income) for the last [count] months, oldest first.
List<MonthTotal> monthlyTotals(Iterable<Entry> entries, String currency, DateTime now, {int count = 6}) {
  final months = [for (var i = count - 1; i >= 0; i--) DateTime(now.year, now.month - i)];
  return [
    for (final m in months)
      MonthTotal(
        m,
        _sum(entries, currency, m, EntryKind.expense),
        _sum(entries, currency, m, EntryKind.income),
      ),
  ];
}

int _sum(Iterable<Entry> entries, String currency, DateTime m, EntryKind k) => entries
    .where((e) => e.kind == k && e.currency == currency && e.date.year == m.year && e.date.month == m.month)
    .fold(0, (a, e) => a + e.amountMinor);

/// Expense total per category in [month], largest first.
List<(String, int)> categoryTotals(Iterable<Entry> entries, String currency, DateTime month) {
  final map = <String, int>{};
  for (final e in entries) {
    if (e.kind != EntryKind.expense || e.currency != currency) continue;
    if (e.date.year != month.year || e.date.month != month.month) continue;
    map[e.category] = (map[e.category] ?? 0) + e.amountMinor;
  }
  final list = map.entries.map((e) => (e.key, e.value)).toList()..sort((a, b) => b.$2.compareTo(a.$2));
  return list;
}
