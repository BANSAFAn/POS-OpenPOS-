import 'package:intl/intl.dart';

class CurrencyFormatter {
  // Base currency is UAH (₴). Exchange rates relative to 1 UAH:
  static const Map<String, double> exchangeRatesToUah = {
    '₴': 1.0,       // UAH base
    r'$': 0.0241,   // 1 USD = 41.5 UAH
    '€': 0.0221,    // 1 EUR = 45.2 UAH
    'zł': 0.0952,   // 1 PLN = 10.5 UAH
    '₸': 12.10,     // 1 UAH = 12.1 KZT
    'Br': 0.0781,   // 1 BYN = 12.8 UAH
  };

  static double convertFromUah(double amountInUah, String targetSymbol) {
    final rate = exchangeRatesToUah[targetSymbol] ?? 1.0;
    return amountInUah * rate;
  }

  static String format(double amountInUah, {String symbol = '₴', bool convert = true}) {
    final effectiveAmount = convert ? convertFromUah(amountInUah, symbol) : amountInUah;
    final formatter = NumberFormat.currency(
      locale: 'uk_UA',
      symbol: symbol,
      decimalDigits: 2,
    );
    return formatter.format(effectiveAmount);
  }
}
