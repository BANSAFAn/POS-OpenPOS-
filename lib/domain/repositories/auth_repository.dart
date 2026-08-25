import '../entities/user.dart';

abstract class AuthRepository {
  Future<User?> loginWithPin(String pin);
  Future<List<User>> getAllUsers();
  Future<void> saveUser(User user);
  Future<void> deleteUser(String id);
  Future<User?> getCurrentUser();
  Future<void> logout();
}
