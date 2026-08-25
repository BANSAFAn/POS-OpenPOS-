import 'package:equatable/equatable.dart';

enum UserRole { admin, manager, cashier }

class User extends Equatable {
  final String id;
  final String name;
  final String pinHash;
  final UserRole role;
  final bool isActive;

  const User({
    required this.id,
    required this.name,
    required this.pinHash,
    required this.role,
    this.isActive = true,
  });

  bool get isAdmin => role == UserRole.admin;
  bool get isManager => role == UserRole.manager || role == UserRole.admin;

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'pin_hash': pinHash,
      'role': role.name,
      'is_active': isActive ? 1 : 0,
    };
  }

  factory User.fromMap(Map<String, dynamic> map) {
    return User(
      id: map['id'] as String,
      name: map['name'] as String,
      pinHash: map['pin_hash'] as String,
      role: UserRole.values.firstWhere(
        (r) => r.name == map['role'],
        orElse: () => UserRole.cashier,
      ),
      isActive: (map['is_active'] as int? ?? 1) == 1,
    );
  }

  @override
  List<Object?> get props => [id, name, pinHash, role, isActive];
}
