import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../domain/entities/product.dart';
import '../../domain/entities/cart_item.dart';
import '../../domain/entities/customer.dart';

class CartState {
  final List<CartItem> items;
  final double globalDiscountPercent;
  final Customer? customer;
  final double bonusesToRedeem; // Списання бонусів (1 бонус = 1 ₴)

  const CartState({
    this.items = const [],
    this.globalDiscountPercent = 0.0,
    this.customer,
    this.bonusesToRedeem = 0.0,
  });

  int get totalItemsCount => items.fold(0, (sum, item) => sum + item.quantity.toInt());

  double get subtotal => items.fold(0.0, (sum, item) => sum + (item.unitPrice * item.quantity));

  double get itemDiscountsTotal => items.fold(
        0.0,
        (sum, item) => sum + ((item.unitPrice * (item.discountPercent / 100.0)) * item.quantity),
      );

  double get customerDiscountPercent => customer?.personalDiscountPercent ?? 0.0;

  double get effectiveGlobalDiscountPercent =>
      globalDiscountPercent > customerDiscountPercent ? globalDiscountPercent : customerDiscountPercent;

  double get globalDiscountAmount {
    final subtotalAfterItemDiscounts = subtotal - itemDiscountsTotal;
    return subtotalAfterItemDiscounts * (effectiveGlobalDiscountPercent / 100.0);
  }

  double get totalDiscountAmount => itemDiscountsTotal + globalDiscountAmount;

  double get amountBeforeBonuses => (subtotal - totalDiscountAmount).clamp(0.0, double.infinity);

  double get totalAmount => (amountBeforeBonuses - bonusesToRedeem).clamp(0.0, double.infinity);

  double get taxAmount => totalAmount - (totalAmount / 1.20); // 20% VAT

  double get cashbackToEarn => (totalAmount * 0.05); // 5% bonus earned on purchase

  CartState copyWith({
    List<CartItem>? items,
    double? globalDiscountPercent,
    Customer? customer,
    bool clearCustomer = false,
    double? bonusesToRedeem,
  }) {
    return CartState(
      items: items ?? this.items,
      globalDiscountPercent: globalDiscountPercent ?? this.globalDiscountPercent,
      customer: clearCustomer ? null : (customer ?? this.customer),
      bonusesToRedeem: bonusesToRedeem ?? this.bonusesToRedeem,
    );
  }
}

class CartNotifier extends StateNotifier<CartState> {
  CartNotifier() : super(const CartState());

  void addProduct(Product product, {double quantity = 1.0}) {
    final existingIndex = state.items.indexWhere((item) => item.product.id == product.id);
    if (existingIndex >= 0) {
      final existingItem = state.items[existingIndex];
      final updatedList = List<CartItem>.from(state.items);
      updatedList[existingIndex] = existingItem.copyWith(quantity: existingItem.quantity + quantity);
      state = state.copyWith(items: updatedList);
    } else {
      final newItem = CartItem(product: product, quantity: quantity);
      state = state.copyWith(items: [...state.items, newItem]);
    }
  }

  void updateQuantity(String productId, double quantity) {
    if (quantity <= 0) {
      removeItem(productId);
      return;
    }
    final updatedList = state.items.map((item) {
      if (item.product.id == productId) {
        return item.copyWith(quantity: quantity);
      }
      return item;
    }).toList();
    state = state.copyWith(items: updatedList);
  }

  void setItemDiscount(String productId, double discountPercent) {
    final updatedList = state.items.map((item) {
      if (item.product.id == productId) {
        return item.copyWith(discountPercent: discountPercent);
      }
      return item;
    }).toList();
    state = state.copyWith(items: updatedList);
  }

  void setGlobalDiscount(double percent) {
    state = state.copyWith(globalDiscountPercent: percent);
  }

  void attachCustomer(Customer customer) {
    state = state.copyWith(customer: customer);
  }

  void detachCustomer() {
    state = state.copyWith(clearCustomer: true, bonusesToRedeem: 0.0);
  }

  void setBonusesToRedeem(double bonuses) {
    final maxAllowed = state.customer?.bonusBalance ?? 0.0;
    final capped = bonuses.clamp(0.0, maxAllowed > state.amountBeforeBonuses ? state.amountBeforeBonuses : maxAllowed);
    state = state.copyWith(bonusesToRedeem: capped);
  }

  void removeItem(String productId) {
    final updatedList = state.items.where((item) => item.product.id != productId).toList();
    state = state.copyWith(items: updatedList);
  }

  void clearCart() {
    state = const CartState();
  }
}

final cartProvider = StateNotifierProvider<CartNotifier, CartState>((ref) {
  return CartNotifier();
});
