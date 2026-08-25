import 'package:sqflite/sqflite.dart';
import '../../core/security/pci_dss_helper.dart';
import '../../domain/entities/user.dart';
import '../../domain/repositories/auth_repository.dart';
import '../datasources/app_database.dart';
import '../datasources/secure_storage_datasource.dart';

class AuthRepositoryImpl implements AuthRepository {
  final AppDatabase _dbProvider = AppDatabase.instance;
  final SecureStorageDatasource _secureStorage = SecureStorageDatasource();
  User? _cachedUser;

  @override
  Future<User?> loginWithPin(String pin) async {
    final db = await _dbProvider.database;
    final pinHash = PciDssHelper.hashPin(pin);

    final maps = await db.query(
      'users',
      where: 'pin_hash = ? AND is_active = 1',
      whereArgs: [pinHash],
      limit: 1,
    );

    if (maps.isNotEmpty) {
      final user = User.fromMap(maps.first);
      _cachedUser = user;
      await _secureStorage.saveActiveCashierId(user.id);
      return user;
    }
    return null;
  }

  @override
  Future<List<User>> getAllUsers() async {
    final db = await _dbProvider.database;
    final maps = await db.query('users', orderBy: 'name ASC');
    return maps.map((e) => User.fromMap(e)).toList();
  }

  @override
  Future<void> saveUser(User user) async {
    final db = await _dbProvider.database;
    await db.insert(
      'users',
      user.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  @override
  Future<void> deleteUser(String id) async {
    final db = await _dbProvider.database;
    await db.delete('users', where: 'id = ?', whereArgs: [id]);
  }

  @override
  Future<User?> getCurrentUser() async {
    if (_cachedUser != null) return _cachedUser;
    final cashierId = await _secureStorage.getActiveCashierId();
    if (cashierId != null) {
      final db = await _dbProvider.database;
      final maps = await db.query('users', where: 'id = ?', whereArgs: [cashierId], limit: 1);
      if (maps.isNotEmpty) {
        _cachedUser = User.fromMap(maps.first);
        return _cachedUser;
      }
    }
    return null;
  }

  @override
  Future<void> logout() async {
    _cachedUser = null;
    await _secureStorage.clearSession();
  }
}
