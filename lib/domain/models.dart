/// Core domain models for Kharcha Kro. Pure Dart, no Flutter imports.
library;

/// What kind of money movement an entry records.
///
/// Person-linked kinds change how much someone owes:
/// * [lent]        I gave money to someone          -> they owe me more
/// * [borrowed]    I took money from someone        -> I owe them more
/// * [repaidToMe]  someone paid me back             -> they owe me less
/// * [repaidByMe]  I paid someone back              -> I owe them less
enum EntryKind {
  expense,
  income,
  lent,
  borrowed,
  repaidToMe,
  repaidByMe;

  bool get isDebt => this == lent || this == borrowed;
  bool get isRepayment => this == repaidToMe || this == repaidByMe;
  bool get needsPerson => isDebt || isRepayment;

  /// Money comes into my pocket.
  bool get isIncoming =>
      this == income || this == borrowed || this == repaidToMe;

  String get label => switch (this) {
        EntryKind.expense => 'Expense',
        EntryKind.income => 'Income',
        EntryKind.lent => 'Lent',
        EntryKind.borrowed => 'Borrowed',
        EntryKind.repaidToMe => 'Got back',
        EntryKind.repaidByMe => 'Paid back',
      };

  /// Title used on the amount-entry screen.
  String get actionTitle => switch (this) {
        EntryKind.expense => 'Add expense',
        EntryKind.income => 'Add income',
        EntryKind.lent => 'Lend money',
        EntryKind.borrowed => 'Borrow money',
        EntryKind.repaidToMe => 'Record payment',
        EntryKind.repaidByMe => 'Pay back',
      };

  String get slideVerb => switch (this) {
        EntryKind.expense => 'Slide to save',
        EntryKind.income => 'Slide to add',
        EntryKind.lent => 'Slide to lend',
        EntryKind.borrowed => 'Slide to borrow',
        EntryKind.repaidToMe => 'Slide to settle',
        EntryKind.repaidByMe => 'Slide to pay',
      };
}

enum PaymentMethod {
  cash('Cash'),
  bank('Bank'),
  jazzcash('JazzCash'),
  easypaisa('Easypaisa'),
  card('Card'),
  other('Other');

  const PaymentMethod(this.label);
  final String label;

  static PaymentMethod parse(String? s) =>
      values.firstWhere((m) => m.name == s, orElse: () => PaymentMethod.cash);
}

enum Recurrence {
  none('Does not repeat'),
  weekly('Weekly'),
  monthly('Monthly');

  const Recurrence(this.label);
  final String label;

  static Recurrence parse(String? s) =>
      values.firstWhere((m) => m.name == s, orElse: () => Recurrence.none);

  DateTime next(DateTime from) => switch (this) {
        Recurrence.none => from,
        Recurrence.weekly => from.add(const Duration(days: 7)),
        Recurrence.monthly => DateTime(from.year, from.month + 1,
            from.day.clamp(1, _daysIn(from.year, from.month + 1)), from.hour, from.minute),
      };

  static int _daysIn(int y, int m) => DateTime(y, m + 1, 0).day;
}

class Person {
  const Person({
    required this.id,
    required this.name,
    this.phone,
    required this.createdAt,
  });

  final String id;
  final String name;
  final String? phone;
  final DateTime createdAt;

  String get initials {
    final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return (parts.first[0] + parts.last[0]).toUpperCase();
  }

  String get firstName => name.trim().split(RegExp(r'\s+')).first;

  Person copyWith({String? name, String? phone}) =>
      Person(id: id, name: name ?? this.name, phone: phone ?? this.phone, createdAt: createdAt);

  Map<String, Object?> toJson() => {
        'id': id,
        'name': name,
        'phone': phone,
        'createdAt': createdAt.toIso8601String(),
      };

  factory Person.fromJson(Map<String, Object?> j) => Person(
        id: j['id'] as String,
        name: j['name'] as String,
        phone: j['phone'] as String?,
        createdAt: DateTime.parse(j['createdAt'] as String),
      );
}

class Entry {
  const Entry({
    required this.id,
    required this.kind,
    this.personId,
    required this.amountMinor,
    required this.currency,
    required this.category,
    this.note = '',
    required this.date,
    this.place,
    this.latitude,
    this.longitude,
    this.method = PaymentMethod.cash,
    this.dueDate,
    this.recurrence = Recurrence.none,
    this.receiptPath,
    required this.createdAt,
  });

  final String id;
  final EntryKind kind;
  final String? personId;

  /// Amount in minor units (paisa / cents). Always positive.
  final int amountMinor;
  final String currency;
  final String category;
  final String note;
  final DateTime date;
  final String? place;
  final double? latitude;
  final double? longitude;
  final PaymentMethod method;
  final DateTime? dueDate;
  final Recurrence recurrence;
  final String? receiptPath;
  final DateTime createdAt;

  Entry copyWith({
    int? amountMinor,
    String? note,
    DateTime? date,
    DateTime? dueDate,
    bool clearDueDate = false,
  }) =>
      Entry(
        id: id,
        kind: kind,
        personId: personId,
        amountMinor: amountMinor ?? this.amountMinor,
        currency: currency,
        category: category,
        note: note ?? this.note,
        date: date ?? this.date,
        place: place,
        latitude: latitude,
        longitude: longitude,
        method: method,
        dueDate: clearDueDate ? null : (dueDate ?? this.dueDate),
        recurrence: recurrence,
        receiptPath: receiptPath,
        createdAt: createdAt,
      );

  Map<String, Object?> toJson() => {
        'id': id,
        'kind': kind.name,
        'personId': personId,
        'amountMinor': amountMinor,
        'currency': currency,
        'category': category,
        'note': note,
        'date': date.toIso8601String(),
        'place': place,
        'latitude': latitude,
        'longitude': longitude,
        'method': method.name,
        'dueDate': dueDate?.toIso8601String(),
        'recurrence': recurrence.name,
        'receiptPath': receiptPath,
        'createdAt': createdAt.toIso8601String(),
      };

  factory Entry.fromJson(Map<String, Object?> j) => Entry(
        id: j['id'] as String,
        kind: EntryKind.values.byName(j['kind'] as String),
        personId: j['personId'] as String?,
        amountMinor: (j['amountMinor'] as num).toInt(),
        currency: j['currency'] as String? ?? 'PKR',
        category: j['category'] as String? ?? 'Other',
        note: j['note'] as String? ?? '',
        date: DateTime.parse(j['date'] as String),
        place: j['place'] as String?,
        latitude: (j['latitude'] as num?)?.toDouble(),
        longitude: (j['longitude'] as num?)?.toDouble(),
        method: PaymentMethod.parse(j['method'] as String?),
        dueDate: j['dueDate'] == null ? null : DateTime.parse(j['dueDate'] as String),
        recurrence: Recurrence.parse(j['recurrence'] as String?),
        receiptPath: j['receiptPath'] as String?,
        createdAt: DateTime.parse(j['createdAt'] as String),
      );
}

/// Categories offered as chips, per kind.
class Categories {
  static const expense = [
    'Food', 'Chai', 'Transport', 'Fuel', 'Bills', 'Rent', 'Shopping',
    'Mobile load', 'Health', 'Education', 'Gift', 'Other',
  ];
  static const income = ['Salary', 'Freelance', 'Business', 'Gift', 'Pocket money', 'Other'];
  static const debt = ['Loan', 'Food', 'Rent', 'Shopping', 'Travel', 'Emergency', 'Bill split', 'Other'];

  static List<String> forKind(EntryKind k) => switch (k) {
        EntryKind.expense => expense,
        EntryKind.income => income,
        _ => debt,
      };
}
