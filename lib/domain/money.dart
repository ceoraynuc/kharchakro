import 'package:intl/intl.dart';

class Currency {
  const Currency(this.code, this.symbol, this.name);
  final String code;
  final String symbol;
  final String name;
}

class Currencies {
  static const all = <Currency>[
    Currency('PKR', 'Rs', 'Pakistani Rupee'),
    Currency('USD', r'$', 'US Dollar'),
    Currency('EUR', '€', 'Euro'),
    Currency('GBP', '£', 'British Pound'),
    Currency('AED', 'AED', 'UAE Dirham'),
    Currency('SAR', 'SAR', 'Saudi Riyal'),
    Currency('INR', '₹', 'Indian Rupee'),
    Currency('BDT', '৳', 'Bangladeshi Taka'),
    Currency('CAD', r'C$', 'Canadian Dollar'),
    Currency('AUD', r'A$', 'Australian Dollar'),
  ];

  static Currency of(String code) =>
      all.firstWhere((c) => c.code == code, orElse: () => Currency(code, code, code));
}

/// Formats minor units (paisa / cents) as human money.
class Money {
  static final _whole = NumberFormat('#,##0', 'en_US');
  static final _fraction = NumberFormat('#,##0.00', 'en_US');

  /// "Rs 5,000" or "Rs 5,000.50". Always shows the absolute value.
  static String format(int minor, String currency, {bool forceDecimals = false, bool signed = false}) {
    final c = Currencies.of(currency);
    final abs = minor.abs();
    final body = (abs % 100 == 0 && !forceDecimals) ? _whole.format(abs ~/ 100) : _fraction.format(abs / 100);
    final sign = signed ? (minor < 0 ? '−' : '+') : '';
    return '$sign${c.symbol} $body';
  }

  /// Parses user keypad text like "1250.5" to minor units.
  static int parseMinor(String text) {
    if (text.isEmpty || text == '.') return 0;
    final parts = text.split('.');
    final whole = int.tryParse(parts[0].isEmpty ? '0' : parts[0]) ?? 0;
    var frac = parts.length > 1 ? parts[1] : '';
    frac = '${frac}00'.substring(0, 2);
    return whole * 100 + (int.tryParse(frac) ?? 0);
  }

  /// Applies one keypad key to the typed amount text, enforcing sane limits.
  static String applyKey(String current, String key, {int maxWholeDigits = 9}) {
    if (key == 'back') {
      return current.isEmpty ? current : current.substring(0, current.length - 1);
    }
    if (key == '.') {
      if (current.contains('.')) return current;
      return current.isEmpty ? '0.' : '$current.';
    }
    // digit
    if (current.contains('.')) {
      final frac = current.split('.')[1];
      if (frac.length >= 2) return current;
      return current + key;
    }
    if (current == '0') return key;
    if (current.length >= maxWholeDigits) return current;
    return current + key;
  }

  /// Text shown in the big animated number, with thousands separators.
  static String display(String typed) {
    if (typed.isEmpty) return '0';
    final parts = typed.split('.');
    final whole = _whole.format(int.tryParse(parts[0].isEmpty ? '0' : parts[0]) ?? 0);
    return parts.length > 1 ? '$whole.${parts[1]}' : whole;
  }
}
