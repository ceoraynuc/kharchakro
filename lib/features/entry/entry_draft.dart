import '../../app/providers.dart';
import '../../domain/models.dart';

/// Mutable form state for a new entry while the user fills the screens.
class EntryDraft {
  EntryDraft({required this.kind, this.person, required this.currency, String? category})
      : category = category ?? Categories.forKind(kind).first,
        date = DateTime.now();

  EntryKind kind;
  Person? person;
  String currency;
  String category;
  String note = '';
  DateTime date;
  String? place;
  double? latitude;
  double? longitude;
  PaymentMethod method = PaymentMethod.cash;
  DateTime? dueDate;
  Recurrence recurrence = Recurrence.none;
  String? receiptPath;

  Entry build(int amountMinor) => Entry(
        id: uuid.v4(),
        kind: kind,
        personId: kind.needsPerson ? person?.id : null,
        amountMinor: amountMinor,
        currency: currency,
        category: category,
        note: note.trim(),
        date: date,
        place: (place ?? '').trim().isEmpty ? null : place!.trim(),
        latitude: latitude,
        longitude: longitude,
        method: method,
        dueDate: kind.isDebt ? dueDate : null,
        recurrence: recurrence,
        receiptPath: receiptPath,
        createdAt: DateTime.now(),
      );
}
