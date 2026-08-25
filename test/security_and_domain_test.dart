import 'package:flutter_test/flutter_test.dart';
import 'package:openpos/core/security/pci_dss_helper.dart';
import 'package:openpos/domain/entities/cart_item.dart';
import 'package:openpos/domain/entities/product.dart';

void main() {
  group('PCI DSS Compliance & Security Tests', () {
    test('PAN Masking should only display last 4 digits', () {
      const pan1 = '4111 2222 3333 4567';
      const pan2 = '5500000000001234';

      expect(PciDssHelper.maskCardNumber(pan1), '•••• •••• •••• 4567');
      expect(PciDssHelper.maskCardNumber(pan2), '•••• •••• •••• 1234');
    });

    test('PIN hashing produces consistent SHA-256 digests', () {
      final hash1 = PciDssHelper.hashPin('0000');
      final hash2 = PciDssHelper.hashPin('0000');
      final hashDiff = PciDssHelper.hashPin('1111');

      expect(hash1, equals(hash2));
      expect(hash1, isNot(equals(hashDiff)));
      expect(hash1.length, 64); // 256 bits = 64 hex chars
    });

    test('Payload sanitizer removes sensitive cardholder authentication data', () {
      final payload = {
        'receiptId': 'CHK-001',
        'amount': 150.0,
        'cvv': '123',
        'cvc': '999',
        'pin': '4321',
        'track2': '999888777666',
      };

      PciDssHelper.sanitizePayloadForStorage(payload);

      expect(payload.containsKey('cvv'), isFalse);
      expect(payload.containsKey('cvc'), isFalse);
      expect(payload.containsKey('pin'), isFalse);
      expect(payload.containsKey('track2'), isFalse);
      expect(payload['amount'], 150.0);
    });
  });

  group('Domain Logic & Cart Calculations', () {
    test('CartItem calculates unit price, discounts and totals correctly', () {
      const product = Product(
        id: 'p1',
        name: 'Капучино',
        barcode: '12345',
        category: 'Кава',
        price: 50.0,
      );

      // 2 items with 10% discount
      const cartItem = CartItem(
        product: product,
        quantity: 2.0,
        discountPercent: 10.0,
      );

      expect(cartItem.unitPrice, 50.0);
      expect(cartItem.discountedUnitPrice, 45.0);
      expect(cartItem.totalPrice, 90.0);
    });
  });
}
