import 'package:sqflite/sqflite.dart';
import '../../domain/entities/customer.dart';
import '../../domain/repositories/customer_repository.dart';
import '../datasources/app_database.dart';

class CustomerRepositoryImpl implements CustomerRepository {
  final AppDatabase _dbProvider = AppDatabase.instance;

  @override
  Future<Customer?> findByPhoneOrQr(String query) async {
    final db = await _dbProvider.database;
    final q = query.trim();
    if (q.isEmpty) return null;

    final maps = await db.query(
      'customers',
      where: 'phone = ? OR card_or_qr_code = ?',
      whereArgs: [q, q],
      limit: 1,
    );

    if (maps.isNotEmpty) {
      return Customer.fromMap(maps.first);
    }
    return null;
  }

  @override
  Future<List<Customer>> getAllCustomers() async {
    final db = await _dbProvider.database;
    final maps = await db.query('customers', orderBy: 'name ASC');
    return maps.map((e) => Customer.fromMap(e)).toList();
  }

  @override
  Future<void> saveCustomer(Customer customer) async {
    final db = await _dbProvider.database;
    await db.insert(
      'customers',
      customer.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  @override
  Future<void> adjustBonusBalance(String customerId, double bonusDelta, double saleAmount) async {
    final db = await _dbProvider.database;
    await db.rawUpdate(
      'UPDATE customers SET bonus_balance = bonus_balance + ?, total_spent = total_spent + ? WHERE id = ?',
      [bonusDelta, saleAmount, customerId],
    );
  }
}
