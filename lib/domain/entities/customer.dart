import 'package:equatable/equatable.dart';

enum LoyaltyTier { bronze, silver, gold, vip }

class Customer extends Equatable {
  final String id;
  final String name;
  final String phone;
  final String cardOrQrCode;
  final double bonusBalance; // Накопичені бонуси (1 бонус = 1 ₴)
  final double personalDiscountPercent; // Постійна знижка %
  final LoyaltyTier tier;
  final double totalSpent;
  final DateTime registeredAt;

  const Customer({
    required this.id,
    required this.name,
    required this.phone,
    required this.cardOrQrCode,
    this.bonusBalance = 0.0,
    this.personalDiscountPercent = 0.0,
    this.tier = LoyaltyTier.bronze,
    this.totalSpent = 0.0,
    required this.registeredAt,
  });

  Customer copyWith({
    String? id,
    String? name,
    String? phone,
    String? cardOrQrCode,
    double? bonusBalance,
    double? personalDiscountPercent,
    LoyaltyTier? tier,
    double? totalSpent,
    DateTime? registeredAt,
  }) {
    return Customer(
      id: id ?? this.id,
      name: name ?? this.name,
      phone: phone ?? this.phone,
      cardOrQrCode: cardOrQrCode ?? this.cardOrQrCode,
      bonusBalance: bonusBalance ?? this.bonusBalance,
      personalDiscountPercent: personalDiscountPercent ?? this.personalDiscountPercent,
      tier: tier ?? this.tier,
      totalSpent: totalSpent ?? this.totalSpent,
      registeredAt: registeredAt ?? this.registeredAt,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'phone': phone,
      'card_or_qr_code': cardOrQrCode,
      'bonus_balance': bonusBalance,
      'personal_discount_percent': personalDiscountPercent,
      'tier': tier.name,
      'total_spent': totalSpent,
      'registered_at': registeredAt.toIso8601String(),
    };
  }

  factory Customer.fromMap(Map<String, dynamic> map) {
    return Customer(
      id: map['id'] as String,
      name: map['name'] as String,
      phone: map['phone'] as String,
      cardOrQrCode: map['card_or_qr_code'] as String,
      bonusBalance: (map['bonus_balance'] as num?)?.toDouble() ?? 0.0,
      personalDiscountPercent: (map['personal_discount_percent'] as num?)?.toDouble() ?? 0.0,
      tier: LoyaltyTier.values.firstWhere(
        (t) => t.name == map['tier'],
        orElse: () => LoyaltyTier.bronze,
      ),
      totalSpent: (map['total_spent'] as num?)?.toDouble() ?? 0.0,
      registeredAt: DateTime.parse(map['registered_at'] as String),
    );
  }

  @override
  List<Object?> get props => [
        id,
        name,
        phone,
        cardOrQrCode,
        bonusBalance,
        personalDiscountPercent,
        tier,
        totalSpent,
        registeredAt,
      ];
}
