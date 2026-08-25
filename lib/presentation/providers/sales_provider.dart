import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../../domain/entities/sale_transaction.dart';
import '../../domain/repositories/sales_repository.dart';
import '../../data/repositories_impl/sales_repository_impl.dart';
import '../../data/datasources/app_database.dart';
import 'cart_provider.dart';
import 'auth_provider.dart';
import 'catalog_provider.dart';

final salesRepositoryProvider = Provider<SalesRepository>((ref) {
  return SalesRepositoryImpl();
});

class SalesNotifier extends StateNotifier<AsyncValue<List<SaleTransaction>>> {
  final SalesRepository _repository;
  final Ref _ref;

  SalesNotifier(this._repository, this._ref) : super(const AsyncValue.loading()) {
    loadSalesHistory();
  }

  Future<void> loadSalesHistory() async {
    state = const AsyncValue.loading();
    try {
      final sales = await _repository.getSalesHistory();
      state = AsyncValue.data(sales);
    } catch (e, stack) {
      state = AsyncValue.error(e, stack);
    }
  }

  Future<SaleTransaction?> findSaleByReceiptNumber(String query) async {
    final cleanQuery = query.trim().toUpperCase();
    if (cleanQuery.isEmpty) return null;

    final allSales = state.value ?? await _repository.getSalesHistory();
    for (final s in allSales) {
      if (s.receiptNumber.toUpperCase() == cleanQuery ||
          s.receiptNumber.toUpperCase().endsWith(cleanQuery)) {
        return s;
      }
    }
    return null;
  }

  Future<SaleTransaction> processSale({
    required String paymentMethod,
    required double tenderedAmount,
    String? cardLast4,
  }) async {
    final cart = _ref.read(cartProvider);
    final auth = _ref.read(authProvider);

    final currentUser = auth.currentUser;
    final cashierId = currentUser?.id ?? 'usr_guest';
    final cashierName = currentUser?.name ?? 'Касир';
    final customer = cart.customer;

    final receiptNumber = await _repository.generateNextReceiptNumber();
    final saleId = const Uuid().v4();

    final itemSnapshots = cart.items.map((item) {
      return SaleItemSnapshot(
        productId: item.product.id,
        productName: item.product.name,
        quantity: item.quantity,
        unitPrice: item.unitPrice,
        discountPercent: item.discountPercent,
        totalPrice: item.totalPrice,
      );
    }).toList();

    final change = (tenderedAmount - cart.totalAmount).clamp(0.0, double.infinity);

    final sale = SaleTransaction(
      id: saleId,
      receiptNumber: receiptNumber,
      cashierId: cashierId,
      cashierName: cashierName,
      customerId: customer?.id,
      customerName: customer?.name,
      items: itemSnapshots,
      subtotal: cart.subtotal,
      discountAmount: cart.totalDiscountAmount,
      taxAmount: cart.taxAmount,
      totalAmount: cart.totalAmount,
      paymentMethod: paymentMethod,
      tenderedAmount: tenderedAmount,
      changeAmount: change,
      cardLast4: cardLast4,
      status: 'completed',
      createdAt: DateTime.now(),
    );

    await _repository.recordSale(sale);

    // Audit log
    await AppDatabase.instance.logAppEvent(
      'INFO',
      'SALE',
      'Проведено чек # ${sale.receiptNumber} (${sale.totalAmount.toStringAsFixed(2)} ₴, $paymentMethod) • Касир: $cashierName'
      '${customer != null ? " • Покупець: ${customer.name}" : " • Покупець: Анонімний"}',
    );
    
    _ref.read(cartProvider.notifier).clearCart();
    await _ref.read(catalogProvider.notifier).loadCatalog();
    await loadSalesHistory();

    return sale;
  }

  Future<SaleTransaction> processRefund({
    required SaleTransaction originalSale,
    required List<SaleItemSnapshot> itemsToRefund,
    required String refundPaymentMethod,
    required String reason,
  }) async {
    final auth = _ref.read(authProvider);
    final currentUser = auth.currentUser;
    final cashierId = currentUser?.id ?? 'usr_guest';
    final cashierName = currentUser?.name ?? 'Касир';

    final refundReceiptNumber = 'REF-${originalSale.receiptNumber}';
    final refundId = const Uuid().v4();

    final refundTotal = itemsToRefund.fold(0.0, (sum, i) => sum + i.totalPrice);
    final refundTax = refundTotal - (refundTotal / 1.20);

    final refundTransaction = SaleTransaction(
      id: refundId,
      receiptNumber: refundReceiptNumber,
      cashierId: cashierId,
      cashierName: cashierName,
      customerId: originalSale.customerId,
      customerName: originalSale.customerName,
      items: itemsToRefund,
      subtotal: -refundTotal,
      discountAmount: 0.0,
      taxAmount: -refundTax,
      totalAmount: -refundTotal,
      paymentMethod: refundPaymentMethod,
      tenderedAmount: -refundTotal,
      changeAmount: 0.0,
      cardLast4: originalSale.cardLast4,
      status: 'refunded',
      originalReceiptNumber: originalSale.receiptNumber,
      createdAt: DateTime.now(),
    );

    await _repository.recordSale(refundTransaction);

    // Audit log
    await AppDatabase.instance.logAppEvent(
      'WARN',
      'REFUND',
      'Проведено повернення за чеком # ${originalSale.receiptNumber} на суму -${refundTotal.toStringAsFixed(2)} ₴ • Касир: $cashierName • Причина: $reason',
    );

    await _ref.read(catalogProvider.notifier).loadCatalog();
    await loadSalesHistory();

    return refundTransaction;
  }

  Future<void> cancelSale(String saleId, String reason) async {
    final db = await AppDatabase.instance.database;
    await db.update('sales', {'status': 'cancelled'}, where: 'id = ?', whereArgs: [saleId]);
    await AppDatabase.instance.logAppEvent('WARN', 'SALE', 'Анульовано чек ID: $saleId • Причина: $reason');
    await loadSalesHistory();
  }

  Future<Map<String, dynamic>> getDailySummary(DateTime date) async {
    return await _repository.getDailyShiftSummary(date);
  }

  Future<Map<String, dynamic>> getShiftSummary({required DateTime openedAt, DateTime? closedAt}) async {
    return await _repository.getShiftSummary(openedAt: openedAt, closedAt: closedAt);
  }
}

final salesProvider = StateNotifierProvider<SalesNotifier, AsyncValue<List<SaleTransaction>>>((ref) {
  final repository = ref.watch(salesRepositoryProvider);
  return SalesNotifier(repository, ref);
});
