import 'package:flutter_test/flutter_test.dart';
import 'package:openpos/core/utils/i18n.dart';
import 'package:openpos/core/utils/currency_formatter.dart';
import 'package:openpos/domain/entities/sale_transaction.dart';

void main() {
  group('Multilingual & Currency Conversion Tests', () {
    test('I18n translations work across all 7 languages', () {
      final languages = ['uk', 'en', 'de', 'pl', 'be', 'kk', 'fr'];
      final requiredKeys = [
        'register',
        'inventory',
        'reports',
        'settings',
        'openShift',
        'closeShift',
        'shiftClosedBanner',
        'electronicReceipt',
        'copyReceipt',
        'addProduct',
        'totalRevenue',
        'bonuses',
      ];

      for (final lang in languages) {
        for (final key in requiredKeys) {
          final translated = I18n.tr(key, lang);
          expect(translated, isNotEmpty, reason: 'Key $key must have a translation in $lang');
          expect(translated, isNot(key), reason: 'Key $key should not return the raw key name in $lang');
        }
      }
    });

    test('Currency auto-conversion recalculates amounts based on exchange rates', () {
      const uahAmount = 165.0;

      final usdFormatted = CurrencyFormatter.format(uahAmount, symbol: r'$');
      expect(usdFormatted, contains(r'$'));
      expect(CurrencyFormatter.convertFromUah(uahAmount, r'$'), closeTo(3.98, 0.05));

      final eurFormatted = CurrencyFormatter.format(uahAmount, symbol: '€');
      expect(eurFormatted, contains('€'));
      expect(CurrencyFormatter.convertFromUah(uahAmount, '€'), closeTo(3.65, 0.05));

      final plnFormatted = CurrencyFormatter.format(uahAmount, symbol: 'zł');
      expect(plnFormatted, contains('zł'));
      expect(CurrencyFormatter.convertFromUah(uahAmount, 'zł'), closeTo(15.71, 0.1));
    });

    test('SaleTransaction preserves customer info and status accurately', () {
      final sale = SaleTransaction(
        id: 's1',
        receiptNumber: 'CHK-001',
        cashierId: 'c1',
        cashierName: 'Олена',
        customerId: 'cust_1',
        customerName: 'Олександр Коваленко',
        items: const [],
        subtotal: 165.0,
        taxAmount: 27.5,
        totalAmount: 165.0,
        paymentMethod: 'card',
        tenderedAmount: 165.0,
        status: 'completed',
        createdAt: DateTime.now(),
      );

      expect(sale.isCompleted, isTrue);
      expect(sale.customerName, 'Олександр Коваленко');
      expect(sale.toMap()['customer_name'], 'Олександр Коваленко');
    });
  });
}
