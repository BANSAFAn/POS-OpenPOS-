import 'package:equatable/equatable.dart';
import 'cart_item.dart';
import 'customer.dart';

class HeldOrder extends Equatable {
  final String id;
  final String title;
  final List<CartItem> items;
  final Customer? customer;
  final double totalAmount;
  final DateTime createdAt;

  const HeldOrder({
    required this.id,
    required this.title,
    required this.items,
    this.customer,
    required this.totalAmount,
    required this.createdAt,
  });

  @override
  List<Object?> get props => [id, title, items, customer, totalAmount, createdAt];
}
