import 'package:intl/intl.dart';
import '../../domain/entities/sale_transaction.dart';
import '../../domain/repositories/sales_repository.dart';
import '../datasources/app_database.dart';

class SalesRepositoryImpl implements SalesRepository {
  final AppDatabase _dbProvider = AppDatabase.instance;

  @override
  Future<void> recordSale(SaleTransaction sale) async {
    final db = await _dbProvider.database;
    await db.transaction((txn) async {
      await txn.insert('sales', sale.toMap());

      for (final item in sale.items) {
        await txn.insert('sale_items', item.toMap(sale.id));
        final isRefund = sale.status == 'refunded' || sale.totalAmount < 0;
        if (isRefund) {
          await txn.rawUpdate(
            'UPDATE products SET stock_quantity = stock_quantity + ? WHERE id = ?',
            [item.quantity.abs(), item.productId],
          );
        } else {
          await txn.rawUpdate(
            'UPDATE products SET stock_quantity = stock_quantity - ? WHERE id = ?',
            [item.quantity, item.productId],
          );
        }
      }
    });
  }

  @override
  Future<List<SaleTransaction>> getSalesHistory({DateTime? startDate, DateTime? endDate}) async {
    final db = await _dbProvider.database;
    String whereClause = '';
    List<dynamic> whereArgs = [];

    if (startDate != null && endDate != null) {
      whereClause = 'WHERE created_at BETWEEN ? AND ?';
      whereArgs = [startDate.toIso8601String(), endDate.toIso8601String()];
    }

    final saleMaps = await db.rawQuery(
      'SELECT * FROM sales $whereClause ORDER BY created_at DESC',
      whereArgs,
    );

    final List<SaleTransaction> result = [];
    for (final sMap in saleMaps) {
      final saleId = sMap['id'] as String;
      final itemMaps = await db.query(
        'sale_items',
        where: 'sale_id = ?',
        whereArgs: [saleId],
      );
      final items = itemMaps.map((e) => SaleItemSnapshot.fromMap(e)).toList();
      result.add(SaleTransaction.fromMap(sMap, items));
    }
    return result;
  }

  @override
  Future<Map<String, dynamic>> getDailyShiftSummary(DateTime date) async {
    final db = await _dbProvider.database;
    final startOfDay = DateTime(date.year, date.month, date.day).toIso8601String();
    final endOfDay = DateTime(date.year, date.month, date.day, 23, 59, 59).toIso8601String();

    final result = await db.rawQuery(
      '''
      SELECT 
        COUNT(*) as total_transactions,
        COALESCE(SUM(total_amount), 0.0) as total_revenue,
        COALESCE(SUM(CASE WHEN payment_method = 'cash' THEN total_amount ELSE 0.0 END), 0.0) as cash_total,
        COALESCE(SUM(CASE WHEN payment_method = 'card' THEN total_amount ELSE 0.0 END), 0.0) as card_total,
        COALESCE(SUM(CASE WHEN payment_method = 'qr' THEN total_amount ELSE 0.0 END), 0.0) as qr_total,
        COALESCE(SUM(discount_amount), 0.0) as discount_total,
        COALESCE(SUM(tax_amount), 0.0) as tax_total
      FROM sales
      WHERE created_at BETWEEN ? AND ? AND status != 'cancelled'
      ''',
      [startOfDay, endOfDay],
    );

    if (result.isNotEmpty) {
      return result.first;
    }
    return {
      'total_transactions': 0,
      'total_revenue': 0.0,
      'cash_total': 0.0,
      'card_total': 0.0,
      'qr_total': 0.0,
      'discount_total': 0.0,
      'tax_total': 0.0,
    };
  }

  @override
  Future<Map<String, dynamic>> getShiftSummary({required DateTime openedAt, DateTime? closedAt}) async {
    final db = await _dbProvider.database;
    final startStr = openedAt.toIso8601String();
    final endStr = (closedAt ?? DateTime.now()).toIso8601String();

    final salesResult = await db.rawQuery(
      '''
      SELECT 
        COUNT(*) as total_transactions,
        COALESCE(SUM(total_amount), 0.0) as total_revenue,
        COALESCE(SUM(CASE WHEN payment_method = 'cash' THEN total_amount ELSE 0.0 END), 0.0) as cash_total,
        COALESCE(SUM(CASE WHEN payment_method = 'card' THEN total_amount ELSE 0.0 END), 0.0) as card_total,
        COALESCE(SUM(CASE WHEN payment_method = 'qr' THEN total_amount ELSE 0.0 END), 0.0) as qr_total,
        COALESCE(SUM(discount_amount), 0.0) as discount_total,
        COALESCE(SUM(tax_amount), 0.0) as tax_total
      FROM sales
      WHERE created_at >= ? AND created_at <= ? AND status != 'cancelled'
      ''',
      [startStr, endStr],
    );

    final cashOpsResult = await db.rawQuery(
      '''
      SELECT
        COALESCE(SUM(CASE WHEN type = 'cashIn' THEN amount ELSE 0.0 END), 0.0) as cash_in_total,
        COALESCE(SUM(CASE WHEN type != 'cashIn' THEN amount ELSE 0.0 END), 0.0) as cash_out_total
      FROM cash_operations
      WHERE created_at >= ? AND created_at <= ?
      ''',
      [startStr, endStr],
    );

    final salesMap = salesResult.isNotEmpty ? salesResult.first : <String, dynamic>{};
    final cashOpsMap = cashOpsResult.isNotEmpty ? cashOpsResult.first : <String, dynamic>{};

    return {
      'total_transactions': salesMap['total_transactions'] ?? 0,
      'total_revenue': (salesMap['total_revenue'] as num?)?.toDouble() ?? 0.0,
      'cash_total': (salesMap['cash_total'] as num?)?.toDouble() ?? 0.0,
      'card_total': (salesMap['card_total'] as num?)?.toDouble() ?? 0.0,
      'qr_total': (salesMap['qr_total'] as num?)?.toDouble() ?? 0.0,
      'discount_total': (salesMap['discount_total'] as num?)?.toDouble() ?? 0.0,
      'tax_total': (salesMap['tax_total'] as num?)?.toDouble() ?? 0.0,
      'cash_in_total': (cashOpsMap['cash_in_total'] as num?)?.toDouble() ?? 0.0,
      'cash_out_total': (cashOpsMap['cash_out_total'] as num?)?.toDouble() ?? 0.0,
    };
  }

  @override
  Future<String> generateNextReceiptNumber() async {
    final db = await _dbProvider.database;
    final countResult = await db.rawQuery('SELECT COUNT(*) as count FROM sales');
    final count = (countResult.first['count'] as int? ?? 0) + 1;
    final datePrefix = DateFormat('yyMMdd').format(DateTime.now());
    return 'CHK-$datePrefix-${count.toString().padLeft(4, '0')}';
  }
}
