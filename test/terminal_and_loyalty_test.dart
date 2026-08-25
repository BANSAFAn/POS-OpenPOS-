import 'package:flutter_test/flutter_test.dart';
import 'package:openpos/core/services/payment_terminal_service.dart';
import 'package:openpos/domain/entities/customer.dart';
import 'package:openpos/domain/entities/product.dart';
import 'package:openpos/presentation/providers/cart_provider.dart';

void main() {
  group('Bank POS Terminal Automated Workflow Tests', () {
    test('Terminal processing sends amount and returns RRN, auth code, and bank slip without manual card input', () async {
      final response = await PaymentTerminalService.processTerminalPayment(
        amount: 250.0,
        currencySymbol: '₴',
        protocol: TerminalProtocol.privatBankBgc,
      );

      expect(response.isSuccess, isTrue);
      expect(response.rrn, isNotNull);
      expect(response.authCode, isNotNull);
      expect(response.cardMask, isNotNull);
      expect(response.cardMask!.length, 4); // Only last 4 digits
      expect(response.bankName, contains('ПриватБанк'));
      expect(response.terminalSlipText, contains('ЧЕК ПЛАТІЖНОГО ТЕРМІНАЛУ'));
      expect(response.terminalSlipText, contains('250'));
    });
  });

  group('Customer Loyalty & Bonus System Tests', () {
    test('Customer personal discount and bonus redemption update cart total correctly', () {
      final cartNotifier = CartNotifier();

      const product = Product(
        id: 'p1',
        name: 'Круасан',
        barcode: '111',
        category: 'Випічка',
        price: 100.0,
      );

      // Customer with 10% discount and 20 bonuses
      final customer = Customer(
        id: 'c1',
        name: 'Олександр',
        phone: '0970000000',
        cardOrQrCode: 'QR-777',
        bonusBalance: 20.0,
        personalDiscountPercent: 10.0,
        registeredAt: DateTime.now(),
      );

      // Add 2 croissants (2 x 100 = 200 ₴)
      cartNotifier.addProduct(product, quantity: 2.0);
      expect(cartNotifier.state.subtotal, 200.0);

      // Attach customer (10% discount applies: 200 - 20 = 180 ₴)
      cartNotifier.attachCustomer(customer);
      expect(cartNotifier.state.amountBeforeBonuses, 180.0);

      // Redeem 20 bonuses (180 - 20 = 160 ₴)
      cartNotifier.setBonusesToRedeem(20.0);
      expect(cartNotifier.state.totalAmount, 160.0);

      // 5% cashback on 160 ₴ = 8 ₴
      expect(cartNotifier.state.cashbackToEarn, 8.0);
    });
  });
}
