import '../entities/product.dart';

abstract class ProductRepository {
  Future<List<Product>> getAllProducts();
  Future<List<Product>> searchProducts(String query);
  Future<List<String>> getCategories();
  Future<Product?> getProductByBarcode(String barcode);
  Future<void> saveProduct(Product product);
  Future<void> deleteProduct(String id);
  Future<void> adjustStock(String productId, double quantityDelta);
}
