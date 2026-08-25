import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import 'package:intl/intl.dart';
import '../../domain/entities/held_order.dart';
import 'cart_provider.dart';

class HeldOrdersNotifier extends StateNotifier<List<HeldOrder>> {
  final Ref _ref;

  HeldOrdersNotifier(this._ref) : super([]);

  bool parkCurrentCart([String? customTitle]) {
    final cart = _ref.read(cartProvider);
    if (cart.items.isEmpty) return false;

    final time = DateFormat('HH:mm:ss').format(DateTime.now());
    final title = customTitle != null && customTitle.isNotEmpty
        ? customTitle
        : 'Чек від $time (${cart.totalItemsCount} тов.)';

    final order = HeldOrder(
      id: const Uuid().v4(),
      title: title,
      items: List.from(cart.items),
      customer: cart.customer,
      totalAmount: cart.totalAmount,
      createdAt: DateTime.now(),
    );

    state = [...state, order];
    _ref.read(cartProvider.notifier).clearCart();
    return true;
  }

  void restoreOrder(String orderId) {
    final index = state.indexWhere((o) => o.id == orderId);
    if (index >= 0) {
      final order = state[index];
      final cartNotifier = _ref.read(cartProvider.notifier);
      cartNotifier.clearCart();

      for (final item in order.items) {
        cartNotifier.addProduct(item.product, quantity: item.quantity);
      }

      if (order.customer != null) {
        cartNotifier.attachCustomer(order.customer!);
      }

      // Remove from held orders
      state = state.where((o) => o.id != orderId).toList();
    }
  }

  void deleteOrder(String orderId) {
    state = state.where((o) => o.id != orderId).toList();
  }
}

final heldOrdersProvider = StateNotifierProvider<HeldOrdersNotifier, List<HeldOrder>>((ref) {
  return HeldOrdersNotifier(ref);
});
