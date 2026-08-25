import 'package:sqflite/sqflite.dart';
import '../../domain/entities/product.dart';
import '../../domain/repositories/product_repository.dart';
import '../datasources/app_database.dart';

class ProductRepositoryImpl implements ProductRepository {
  final AppDatabase _dbProvider = AppDatabase.instance;

  @override
  Future<List<Product>> getAllProducts() async {
    final db = await _dbProvider.database;
    final maps = await db.query('products', orderBy: 'name ASC');
    return maps.map((e) => Product.fromMap(e)).toList();
  }

  @override
  Future<List<Product>> searchProducts(String query) async {
    final db = await _dbProvider.database;
    final q = query.trim();
    if (q.isEmpty) return getAllProducts();

    final maps = await db.rawQuery(
      '''
      SELECT * FROM products 
      WHERE name LIKE ? OR barcode LIKE ? OR category LIKE ?
      ORDER BY name ASC
      ''',
      ['%$q%', '%$q%', '%$q%'],
    );
    return maps.map((e) => Product.fromMap(e)).toList();
  }

  @override
  Future<List<String>> getCategories() async {
    final db = await _dbProvider.database;
    final result = await db.rawQuery('SELECT DISTINCT category FROM products WHERE category IS NOT NULL');
    return result.map((r) => r['category'] as String).toList();
  }

  @override
  Future<Product?> getProductByBarcode(String barcode) async {
    final db = await _dbProvider.database;
    final maps = await db.query(
      'products',
      where: 'barcode = ?',
      whereArgs: [barcode],
      limit: 1,
    );
    if (maps.isNotEmpty) {
      return Product.fromMap(maps.first);
    }
    return null;
  }

  @override
  Future<void> saveProduct(Product product) async {
    final db = await _dbProvider.database;
    await db.insert(
      'products',
      product.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  @override
  Future<void> deleteProduct(String id) async {
    final db = await _dbProvider.database;
    await db.delete('products', where: 'id = ?', whereArgs: [id]);
  }

  @override
  Future<void> adjustStock(String productId, double quantityDelta) async {
    final db = await _dbProvider.database;
    await db.rawUpdate(
      'UPDATE products SET stock_quantity = stock_quantity + ? WHERE id = ?',
      [quantityDelta, productId],
    );
  }
}
