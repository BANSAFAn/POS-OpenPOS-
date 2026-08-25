import 'package:equatable/equatable.dart';

class WorkShift extends Equatable {
  final String id;
  final int shiftNumber;
  final String cashierId;
  final String cashierName;
  final DateTime openedAt;
  final DateTime? closedAt;
  final double openingCash;
  final double? closingCash;
  final double? expectedCash;
  final double? cashDifference;
  final double totalRevenue;
  final int salesCount;
  final String status; // 'open', 'closed'

  const WorkShift({
    required this.id,
    required this.shiftNumber,
    required this.cashierId,
    required this.cashierName,
    required this.openedAt,
    this.closedAt,
    required this.openingCash,
    this.closingCash,
    this.expectedCash,
    this.cashDifference,
    this.totalRevenue = 0.0,
    this.salesCount = 0,
    this.status = 'open',
  });

  bool get isOpen => status == 'open';

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'shift_number': shiftNumber,
      'cashier_id': cashierId,
      'cashier_name': cashierName,
      'opened_at': openedAt.toIso8601String(),
      'closed_at': closedAt?.toIso8601String(),
      'opening_cash': openingCash,
      'closing_cash': closingCash,
      'expected_cash': expectedCash,
      'cash_difference': cashDifference,
      'total_revenue': totalRevenue,
      'sales_count': salesCount,
      'status': status,
    };
  }

  factory WorkShift.fromMap(Map<String, dynamic> map) {
    return WorkShift(
      id: map['id'] as String,
      shiftNumber: (map['shift_number'] as num?)?.toInt() ?? 1,
      cashierId: map['cashier_id'] as String,
      cashierName: map['cashier_name'] as String,
      openedAt: DateTime.parse(map['opened_at'] as String),
      closedAt: map['closed_at'] != null ? DateTime.parse(map['closed_at'] as String) : null,
      openingCash: (map['opening_cash'] as num).toDouble(),
      closingCash: (map['closing_cash'] as num?)?.toDouble(),
      expectedCash: (map['expected_cash'] as num?)?.toDouble(),
      cashDifference: (map['cash_difference'] as num?)?.toDouble(),
      totalRevenue: (map['total_revenue'] as num?)?.toDouble() ?? 0.0,
      salesCount: (map['sales_count'] as num?)?.toInt() ?? 0,
      status: map['status'] as String? ?? 'open',
    );
  }

  @override
  List<Object?> get props => [
        id,
        shiftNumber,
        cashierId,
        cashierName,
        openedAt,
        closedAt,
        openingCash,
        closingCash,
        expectedCash,
        cashDifference,
        totalRevenue,
        salesCount,
        status,
      ];
}
