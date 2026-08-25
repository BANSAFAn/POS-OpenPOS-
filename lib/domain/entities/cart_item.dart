import 'package:equatable/equatable.dart';
import 'product.dart';

class CartItem extends Equatable {
  final Product product;
  final double quantity;
  final double discountPercent;
  final String? note;

  const CartItem({
    required this.product,
    this.quantity = 1.0,
    this.discountPercent = 0.0,
    this.note,
  });

  double get unitPrice => product.price;

  double get discountedUnitPrice =>
      unitPrice * (1.0 - (discountPercent / 100.0));

  double get totalPrice => discountedUnitPrice * quantity;

  double get totalTaxAmount {
    if (!product.isTaxable) return 0.0;
    // Default 20% VAT included calculation
    return totalPrice - (totalPrice / 1.20);
  }

  CartItem copyWith({
    Product? product,
    double? quantity,
    double? discountPercent,
    String? note,
  }) {
    return CartItem(
      product: product ?? this.product,
      quantity: quantity ?? this.quantity,
      discountPercent: discountPercent ?? this.discountPercent,
      note: note ?? this.note,
    );
  }

  @override
  List<Object?> get props => [product, quantity, discountPercent, note];
}
