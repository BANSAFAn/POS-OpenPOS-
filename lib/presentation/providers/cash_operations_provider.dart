import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../../domain/entities/cash_operation.dart';
import '../../data/datasources/app_database.dart';
import 'auth_provider.dart';

class CashOperationsNotifier extends StateNotifier<AsyncValue<List<CashOperation>>> {
  final Ref _ref;

  CashOperationsNotifier(this._ref) : super(const AsyncValue.loading()) {
    loadOperations();
  }

  Future<void> loadOperations() async {
    state = const AsyncValue.loading();
    try {
      final db = await AppDatabase.instance.database;
      final maps = await db.query('cash_operations', orderBy: 'created_at DESC');
      final list = maps.map((m) => CashOperation.fromMap(m)).toList();
      state = AsyncValue.data(list);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<void> recordOperation({
    required CashOperationType type,
    required double amount,
    required String comment,
    String? approvedByUserId,
    String? approvedByUserName,
  }) async {
    final user = _ref.read(authProvider).currentUser;
    final op = CashOperation(
      id: const Uuid().v4(),
      type: type,
      amount: amount,
      comment: comment,
      performedByUserId: user?.id ?? 'usr_guest',
      performedByUserName: user?.name ?? 'Касир',
      approvedByUserId: approvedByUserId,
      approvedByUserName: approvedByUserName,
      createdAt: DateTime.now(),
    );

    final db = await AppDatabase.instance.database;
    await db.insert('cash_operations', op.toMap());

    // Audit log
    await AppDatabase.instance.logAppEvent(
      'INFO',
      'CASH_OP',
      '${type == CashOperationType.cashIn ? "Службове внесення" : "Службовий витяг"} на суму ${amount.toStringAsFixed(2)} ₴ • Касир: ${op.performedByUserName}'
      '${approvedByUserName != null ? " • Погоджено: $approvedByUserName" : ""}'
      '${comment.isNotEmpty ? " • Підстава: $comment" : ""}',
    );

    await loadOperations();
  }
}

final cashOperationsProvider = StateNotifierProvider<CashOperationsNotifier, AsyncValue<List<CashOperation>>>((ref) {
  return CashOperationsNotifier(ref);
});
