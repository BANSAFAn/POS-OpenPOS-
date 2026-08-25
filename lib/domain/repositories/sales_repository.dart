import '../entities/sale_transaction.dart';

abstract class SalesRepository {
  Future<void> recordSale(SaleTransaction sale);
  Future<List<SaleTransaction>> getSalesHistory({DateTime? startDate, DateTime? endDate});
  Future<Map<String, dynamic>> getDailyShiftSummary(DateTime date);
  Future<Map<String, dynamic>> getShiftSummary({required DateTime openedAt, DateTime? closedAt});
  Future<String> generateNextReceiptNumber();
}
