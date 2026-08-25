import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:openpos/domain/entities/product.dart';
import 'package:openpos/presentation/providers/cart_provider.dart';
import 'package:openpos/presentation/providers/held_orders_provider.dart';

void main() {
  group('Held Orders / Park Cart Tests', () {
    test('Parking current cart saves items and clears active register', () {
      final container = ProviderContainer();

      const product = Product(
        id: 'p_latte',
        name: 'Латте 350мл',
        barcode: '482000001002',
        category: 'Кава',
        price: 65.0,
      );

      // 1. Add product to cart
      container.read(cartProvider.notifier).addProduct(product, quantity: 2.0);
      expect(container.read(cartProvider).items.length, 1);
      expect(container.read(cartProvider).totalAmount, 130.0);

      // 2. Park cart
      final success = container.read(heldOrdersProvider.notifier).parkCurrentCart('Замовлення клієнта #1');
      expect(success, isTrue);

      // 3. Verify active cart is now empty
      expect(container.read(cartProvider).items.isEmpty, isTrue);

      // 4. Verify held orders contains the parked cart
      final heldList = container.read(heldOrdersProvider);
      expect(heldList.length, 1);
      expect(heldList.first.title, 'Замовлення клієнта #1');
      expect(heldList.first.totalAmount, 130.0);

      // 5. Restore parked order
      container.read(heldOrdersProvider.notifier).restoreOrder(heldList.first.id);
      expect(container.read(cartProvider).items.length, 1);
      expect(container.read(cartProvider).totalAmount, 130.0);
      expect(container.read(heldOrdersProvider).isEmpty, isTrue);
    });
  });
}
