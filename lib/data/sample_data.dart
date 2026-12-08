import 'package:uuid/uuid.dart';

import '../domain/models.dart';

/// Fictional demo data so a new user can explore the app (Settings → Try
/// sample data). Names are made up.
(List<Person>, List<Entry>) buildSampleData(DateTime now, String currency) {
  const uuid = Uuid();
  final created = now.subtract(const Duration(days: 60));
  Person person(String name, [String? phone]) => Person(id: uuid.v4(), name: name, phone: phone, createdAt: created);
  final ali = person('Ali Raza', '03001234567');
  final sara = person('Sara Ahmed');
  final hamza = person('Hamza Butt');
  final ayesha = person('Ayesha Khan');
  final bilal = person('Bilal Qureshi');

  DateTime ago(int days, [int hour = 13, int minute = 10]) {
    final d = now.subtract(Duration(days: days));
    return DateTime(d.year, d.month, d.day, hour, minute);
  }

  Entry e(EntryKind k, int rupees, String cat, DateTime date,
          {Person? p, String note = '', PaymentMethod m = PaymentMethod.cash, DateTime? due, String? place, Recurrence r = Recurrence.none}) =>
      Entry(
        id: uuid.v4(),
        kind: k,
        personId: p?.id,
        amountMinor: rupees * 100,
        currency: currency,
        category: cat,
        note: note,
        date: date,
        method: m,
        dueDate: due,
        place: place,
        recurrence: r,
        createdAt: date,
      );

  final entries = <Entry>[
    // income
    e(EntryKind.income, 85000, 'Salary', ago(37, 10), m: PaymentMethod.bank, note: 'November salary', r: Recurrence.monthly),
    e(EntryKind.income, 85000, 'Salary', ago(7, 10), m: PaymentMethod.bank, note: 'December salary', r: Recurrence.monthly),
    e(EntryKind.income, 12000, 'Freelance', ago(20, 18), m: PaymentMethod.jazzcash, note: 'Logo design'),
    e(EntryKind.income, 18000, 'Freelance', ago(95, 18), m: PaymentMethod.bank, note: 'Website fix'),
    e(EntryKind.income, 85000, 'Salary', ago(68, 10), m: PaymentMethod.bank),
    e(EntryKind.income, 85000, 'Salary', ago(99, 10), m: PaymentMethod.bank),
    e(EntryKind.income, 80000, 'Salary', ago(130, 10), m: PaymentMethod.bank),
    e(EntryKind.income, 80000, 'Salary', ago(160, 10), m: PaymentMethod.bank),
    // expenses this month and earlier
    e(EntryKind.expense, 25000, 'Rent', ago(6, 9), m: PaymentMethod.bank, note: 'Flat rent', r: Recurrence.monthly),
    e(EntryKind.expense, 1450, 'Food', ago(0, 13, 40), place: 'Savour Foods', m: PaymentMethod.cash),
    e(EntryKind.expense, 120, 'Chai', ago(0, 17, 5), place: 'Dhaba near office'),
    e(EntryKind.expense, 4200, 'Fuel', ago(1, 19), m: PaymentMethod.card),
    e(EntryKind.expense, 1000, 'Mobile load', ago(2, 21), m: PaymentMethod.easypaisa),
    e(EntryKind.expense, 6800, 'Bills', ago(3, 11), m: PaymentMethod.jazzcash, note: 'Electricity'),
    e(EntryKind.expense, 3500, 'Shopping', ago(4, 20), note: 'Shoes'),
    e(EntryKind.expense, 650, 'Transport', ago(5, 8), note: 'Careem'),
    e(EntryKind.expense, 2300, 'Food', ago(9, 21), note: 'Family dinner'),
    e(EntryKind.expense, 25000, 'Rent', ago(37, 9), m: PaymentMethod.bank, r: Recurrence.monthly),
    e(EntryKind.expense, 18000, 'Food', ago(40, 12)),
    e(EntryKind.expense, 9000, 'Fuel', ago(45, 12)),
    e(EntryKind.expense, 7000, 'Bills', ago(50, 12)),
    e(EntryKind.expense, 25000, 'Rent', ago(68, 9)),
    e(EntryKind.expense, 21000, 'Food', ago(72, 12)),
    e(EntryKind.expense, 12000, 'Shopping', ago(80, 12)),
    e(EntryKind.expense, 25000, 'Rent', ago(99, 9)),
    e(EntryKind.expense, 26000, 'Food', ago(105, 12)),
    e(EntryKind.expense, 24000, 'Rent', ago(130, 9)),
    e(EntryKind.expense, 19000, 'Food', ago(135, 12)),
    e(EntryKind.expense, 24000, 'Rent', ago(160, 9)),
    e(EntryKind.expense, 15000, 'Shopping', ago(165, 12)),
    // debts
    e(EntryKind.lent, 5000, 'Loan', ago(12, 16), p: ali, note: 'Bike repair', due: now, m: PaymentMethod.cash),
    e(EntryKind.lent, 3000, 'Food', ago(26, 22), p: sara, note: 'Dinner', due: now.subtract(const Duration(days: 4))),
    e(EntryKind.repaidToMe, 1000, 'Loan', ago(10, 15), p: sara, m: PaymentMethod.easypaisa),
    e(EntryKind.borrowed, 8000, 'Emergency', ago(15, 11), p: hamza, due: now.add(const Duration(days: 5)), m: PaymentMethod.jazzcash),
    e(EntryKind.repaidByMe, 2000, 'Loan', ago(3, 18), p: hamza, m: PaymentMethod.jazzcash),
    e(EntryKind.lent, 1500, 'Bill split', ago(1, 22, 41), p: ayesha, note: 'Pizza night'),
    e(EntryKind.lent, 10000, 'Loan', ago(30, 14), p: bilal, due: now.subtract(const Duration(days: 9))),
    e(EntryKind.repaidToMe, 10000, 'Loan', ago(2, 14), p: bilal, m: PaymentMethod.bank),
  ];
  return ([ali, sara, hamza, ayesha, bilal], entries);
}
