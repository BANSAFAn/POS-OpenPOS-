import 'package:equatable/equatable.dart';

enum CashOperationType { cashIn, cashOut, safeDrop }

class CashOperation extends Equatable {
  final String id;
  final CashOperationType type;
  final double amount;
  final String comment;
  final String performedByUserId;
  final String performedByUserName;
  final String? approvedByUserId;
  final String? approvedByUserName;
  final DateTime createdAt;

  const CashOperation({
    required this.id,
    required this.type,
    required this.amount,
    required this.comment,
    required this.performedByUserId,
    required this.performedByUserName,
    this.approvedByUserId,
    this.approvedByUserName,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'type': type.name,
      'amount': amount,
      'comment': comment,
      'performed_by_user_id': performedByUserId,
      'performed_by_user_name': performedByUserName,
      'approved_by_user_id': approvedByUserId,
      'approved_by_user_name': approvedByUserName,
      'created_at': createdAt.toIso8601String(),
    };
  }

  factory CashOperation.fromMap(Map<String, dynamic> map) {
    return CashOperation(
      id: map['id'] as String,
      type: CashOperationType.values.firstWhere(
        (t) => t.name == map['type'],
        orElse: () => CashOperationType.cashOut,
      ),
      amount: (map['amount'] as num).toDouble(),
      comment: map['comment'] as String? ?? '',
      performedByUserId: map['performed_by_user_id'] as String,
      performedByUserName: map['performed_by_user_name'] as String,
      approvedByUserId: map['approved_by_user_id'] as String?,
      approvedByUserName: map['approved_by_user_name'] as String?,
      createdAt: DateTime.parse(map['created_at'] as String),
    );
  }

  @override
  List<Object?> get props => [
        id,
        type,
        amount,
        comment,
        performedByUserId,
        performedByUserName,
        approvedByUserId,
        approvedByUserName,
        createdAt,
      ];
}
