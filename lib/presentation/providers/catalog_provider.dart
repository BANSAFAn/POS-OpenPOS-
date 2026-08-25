import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../domain/entities/product.dart';
import '../../domain/repositories/product_repository.dart';
import '../../data/repositories_impl/product_repository_impl.dart';

final productRepositoryProvider = Provider<ProductRepository>((ref) {
  return ProductRepositoryImpl();
});

class CatalogState {
  final List<Product> products;
  final List<String> categories;
  final String selectedCategory;
  final String searchQuery;
  final bool isLoading;

  const CatalogState({
    this.products = const [],
    this.categories = const [],
    this.selectedCategory = 'all',
    this.searchQuery = '',
    this.isLoading = false,
  });

  List<Product> get filteredProducts {
    return products.where((p) {
      final matchesCategory = selectedCategory == 'all' || p.category == selectedCategory;
      final matchesSearch = searchQuery.isEmpty ||
          p.name.toLowerCase().contains(searchQuery.toLowerCase()) ||
          p.barcode.contains(searchQuery);
      return matchesCategory && matchesSearch;
    }).toList();
  }

  CatalogState copyWith({
    List<Product>? products,
    List<String>? categories,
    String? selectedCategory,
    String? searchQuery,
    bool? isLoading,
  }) {
    return CatalogState(
      products: products ?? this.products,
      categories: categories ?? this.categories,
      selectedCategory: selectedCategory ?? this.selectedCategory,
      searchQuery: searchQuery ?? this.searchQuery,
      isLoading: isLoading ?? this.isLoading,
    );
  }
}

class CatalogNotifier extends StateNotifier<CatalogState> {
  final ProductRepository _repository;

  CatalogNotifier(this._repository) : super(const CatalogState()) {
    loadCatalog();
  }

  Future<void> loadCatalog() async {
    state = state.copyWith(isLoading: true);
    final products = await _repository.getAllProducts();
    final categories = await _repository.getCategories();
    state = state.copyWith(
      products: products,
      categories: categories,
      isLoading: false,
    );
  }

  void setSelectedCategory(String category) {
    state = state.copyWith(selectedCategory: category);
  }

  void setSearchQuery(String query) {
    state = state.copyWith(searchQuery: query);
  }

  Future<Product?> findByBarcode(String barcode) async {
    return await _repository.getProductByBarcode(barcode);
  }

  Future<void> saveProduct(Product product) async {
    await _repository.saveProduct(product);
    await loadCatalog();
  }

  Future<void> deleteProduct(String id) async {
    await _repository.deleteProduct(id);
    await loadCatalog();
  }
}

final catalogProvider = StateNotifierProvider<CatalogNotifier, CatalogState>((ref) {
  final repository = ref.watch(productRepositoryProvider);
  return CatalogNotifier(repository);
});
