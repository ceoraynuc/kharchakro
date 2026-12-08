import 'package:intl/intl.dart';

import 'balances.dart';
import 'money.dart';

/// Polite reminder text for someone who owes me.
String reminderMessage({required String name, required int amountMinor, required String currency, DebtState? oldest, String? fromName}) {
  final first = name.trim().split(RegExp(r'\s+')).first;
  final amt = Money.format(amountMinor, currency);
  final since = oldest == null ? '' : ' from ${DateFormat('d MMM').format(oldest.entry.date)}';
  final due = oldest?.entry.dueDate == null ? '' : ' (due ${DateFormat('d MMM').format(oldest!.entry.dueDate!)})';
  final sign = fromName == null || fromName.trim().isEmpty ? '' : '\n— ${fromName.trim()}';
  return 'Assalam o Alaikum $first! Hope you\'re doing well 🙂\n'
      'Just a gentle reminder about the $amt$since$due. '
      'Whenever it\'s convenient for you. Thanks a lot!$sign';
}

/// Converts a local Pakistani number like 0300-1234567 to 923001234567 for
/// wa.me links. Other numbers are passed through as digits.
String? whatsappNumber(String? phone) {
  if (phone == null) return null;
  var d = phone.replaceAll(RegExp(r'[^0-9+]'), '');
  if (d.startsWith('+')) d = d.substring(1);
  if (d.startsWith('00')) d = d.substring(2);
  if (d.startsWith('0') && d.length == 11) d = '92${d.substring(1)}';
  return d.length >= 10 ? d : null;
}
