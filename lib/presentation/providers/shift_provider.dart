import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../../domain/entities/shift.dart';
import '../../data/datasources/app_database.dart';
import 'auth_provider.dart';
import 'sales_provider.dart';

class ShiftNotifier extends StateNotifier<AsyncValue<WorkShift?>> {
  final Ref _ref;

  ShiftNotifier(this._ref) : super(const AsyncValue.loading()) {
    loadActiveShift();
  }

  Future<void> loadActiveShift() async {
    state = const AsyncValue.loading();
    try {
      final db = await AppDatabase.instance.database;
      final maps = await db.query(
        'shifts',
        where: "status = 'open'",
        orderBy: 'opened_at DESC',
        limit: 1,
      );

      if (maps.isNotEmpty) {
        state = AsyncValue.data(WorkShift.fromMap(maps.first));
      } else {
        state = const AsyncValue.data(null);
      }
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<WorkShift> openShift({required double initialFloatAmount}) async {
    final user = _ref.read(authProvider).currentUser;
    final db = await AppDatabase.instance.database;

    final countResult = await db.rawQuery('SELECT COUNT(*) as cnt FROM shifts');
    final shiftNum = (countResult.first['cnt'] as int? ?? 0) + 1;

    final shift = WorkShift(
      id: const Uuid().v4(),
      shiftNumber: shiftNum,
      cashierId: user?.id ?? 'usr_cashier_1',
      cashierName: user?.name ?? 'Касир',
      openedAt: DateTime.now(),
      openingCash: initialFloatAmount,
      status: 'open',
    );

    await db.insert('shifts', shift.toMap());

    // Audit log
    await AppDatabase.instance.logAppEvent(
      'INFO',
      'AUTH',
      '🟢 ВІДКРИТО ЗМІНУ # $shiftNum • Касир: ${shift.cashierName} • Розмінна каса: ${initialFloatAmount.toStringAsFixed(2)} ₴',
    );

    state = AsyncValue.data(shift);
    return shift;
  }

  Future<WorkShift> closeShift({
    required double actualClosingCash,
  }) async {
    final currentShift = state.value;
    if (currentShift == null) throw Exception('Немає активної відкритої зміни');

    final db = await AppDatabase.instance.database;

    // Calculate sales and cash ops strictly during THIS specific shift
    final shiftSummary = await _ref.read(salesProvider.notifier).getShiftSummary(
          openedAt: currentShift.openedAt,
          closedAt: DateTime.now(),
        );

    final cashSales = (shiftSummary['cash_total'] as num?)?.toDouble() ?? 0.0;
    final cashIn = (shiftSummary['cash_in_total'] as num?)?.toDouble() ?? 0.0;
    final cashOut = (shiftSummary['cash_out_total'] as num?)?.toDouble() ?? 0.0;
    final totalRev = (shiftSummary['total_revenue'] as num?)?.toDouble() ?? 0.0;
    final txCount = (shiftSummary['total_transactions'] as int?) ?? 0;

    final expected = currentShift.openingCash + cashSales + cashIn - cashOut;
    final diff = actualClosingCash - expected;

    final closedShift = WorkShift(
      id: currentShift.id,
      shiftNumber: currentShift.shiftNumber,
      cashierId: currentShift.cashierId,
      cashierName: currentShift.cashierName,
      openedAt: currentShift.openedAt,
      closedAt: DateTime.now(),
      openingCash: currentShift.openingCash,
      closingCash: actualClosingCash,
      expectedCash: expected,
      cashDifference: diff,
      totalRevenue: totalRev,
      salesCount: txCount,
      status: 'closed',
    );

    await db.update('shifts', closedShift.toMap(), where: 'id = ?', whereArgs: [currentShift.id]);

    // Audit log
    await AppDatabase.instance.logAppEvent(
      'INFO',
      'AUTH',
      '🔴 ЗАКРИТО ЗМІНУ (Z-ЗВІТ) # ${currentShift.shiftNumber} • Касир: ${currentShift.cashierName} • Фактична готівка: ${actualClosingCash.toStringAsFixed(2)} ₴ (Різниця: ${diff >= 0 ? "+${diff.toStringAsFixed(2)}" : diff.toStringAsFixed(2)} ₴)',
    );

    state = const AsyncValue.data(null);
    return closedShift;
  }
}

final shiftProvider = StateNotifierProvider<ShiftNotifier, AsyncValue<WorkShift?>>((ref) {
  return ShiftNotifier(ref);
});
