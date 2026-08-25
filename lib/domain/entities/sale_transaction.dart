import 'package:equatable/equatable.dart';

class SaleItemSnapshot extends Equatable {
  final String productId;
  final String productName;
  final double quantity;
  final double unitPrice;
  final double discountPercent;
  final double totalPrice;

  const SaleItemSnapshot({
    required this.productId,
    required this.productName,
    required this.quantity,
    required this.unitPrice,
    this.discountPercent = 0.0,
    required this.totalPrice,
  });

  Map<String, dynamic> toMap(String saleId) {
    return {
      'sale_id': saleId,
      'product_id': productId,
      'product_name': productName,
      'quantity': quantity,
      'unit_price': unitPrice,
      'discount_percent': discountPercent,
      'total_price': totalPrice,
    };
  }

  factory SaleItemSnapshot.fromMap(Map<String, dynamic> map) {
    return SaleItemSnapshot(
      productId: map['product_id'] as String,
      productName: map['product_name'] as String,
      quantity: (map['quantity'] as num).toDouble(),
      unitPrice: (map['unit_price'] as num).toDouble(),
      discountPercent: (map['discount_percent'] as num?)?.toDouble() ?? 0.0,
      totalPrice: (map['total_price'] as num).toDouble(),
    );
  }

  @override
  List<Object?> get props => [productId, productName, quantity, unitPrice, discountPercent, totalPrice];
}

class SaleTransaction extends Equatable {
  final String id;
  final String receiptNumber;
  final String cashierId;
  final String cashierName;
  final String? customerId;
  final String? customerName;
  final List<SaleItemSnapshot> items;
  final double subtotal;
  final double discountAmount;
  final double taxAmount;
  final double totalAmount;
  final String paymentMethod; // 'cash', 'card', 'qr'
  final double tenderedAmount;
  final double changeAmount;
  final String? cardLast4;
  final String status; // 'completed', 'refunded', 'cancelled'
  final String? originalReceiptNumber;
  final DateTime createdAt;

  const SaleTransaction({
    required this.id,
    required this.receiptNumber,
    required this.cashierId,
    required this.cashierName,
    this.customerId,
    this.customerName,
    required this.items,
    required this.subtotal,
    this.discountAmount = 0.0,
    required this.taxAmount,
    required this.totalAmount,
    required this.paymentMethod,
    required this.tenderedAmount,
    this.changeAmount = 0.0,
    this.cardLast4,
    this.status = 'completed',
    this.originalReceiptNumber,
    required this.createdAt,
  });

  bool get isCompleted => status == 'completed';
  bool get isRefunded => status == 'refunded' || totalAmount < 0;
  bool get isCancelled => status == 'cancelled';

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'receipt_number': receiptNumber,
      'cashier_id': cashierId,
      'cashier_name': cashierName,
      'customer_id': customerId,
      'customer_name': customerName,
      'subtotal': subtotal,
      'discount_amount': discountAmount,
      'tax_amount': taxAmount,
      'total_amount': totalAmount,
      'payment_method': paymentMethod,
      'tendered_amount': tenderedAmount,
      'change_amount': changeAmount,
      'card_last4': cardLast4,
      'status': status,
      'original_receipt_number': originalReceiptNumber,
      'created_at': createdAt.toIso8601String(),
    };
  }

  factory SaleTransaction.fromMap(Map<String, dynamic> map, List<SaleItemSnapshot> items) {
    return SaleTransaction(
      id: map['id'] as String,
      receiptNumber: map['receipt_number'] as String,
      cashierId: map['cashier_id'] as String,
      cashierName: map['cashier_name'] as String,
      customerId: map['customer_id'] as String?,
      customerName: map['customer_name'] as String?,
      items: items,
      subtotal: (map['subtotal'] as num).toDouble(),
      discountAmount: (map['discount_amount'] as num?)?.toDouble() ?? 0.0,
      taxAmount: (map['tax_amount'] as num).toDouble(),
      totalAmount: (map['total_amount'] as num).toDouble(),
      paymentMethod: map['payment_method'] as String,
      tenderedAmount: (map['tendered_amount'] as num).toDouble(),
      changeAmount: (map['change_amount'] as num?)?.toDouble() ?? 0.0,
      cardLast4: map['card_last4'] as String?,
      status: map['status'] as String? ?? 'completed',
      originalReceiptNumber: map['original_receipt_number'] as String?,
      createdAt: DateTime.parse(map['created_at'] as String),
    );
  }

  @override
  List<Object?> get props => [
        id,
        receiptNumber,
        cashierId,
        cashierName,
        customerId,
        customerName,
        items,
        subtotal,
        discountAmount,
        taxAmount,
        totalAmount,
        paymentMethod,
        tenderedAmount,
        changeAmount,
        cardLast4,
        status,
        originalReceiptNumber,
        createdAt,
      ];
}
