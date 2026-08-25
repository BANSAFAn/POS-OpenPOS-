import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../../../domain/entities/product.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/i18n.dart';
import '../../providers/catalog_provider.dart';
import '../../providers/settings_provider.dart';

class InventoryScreen extends ConsumerStatefulWidget {
  const InventoryScreen({super.key});

  @override
  ConsumerState<InventoryScreen> createState() => _InventoryScreenState();
}

class _InventoryScreenState extends ConsumerState<InventoryScreen> {
  final TextEditingController _searchController = TextEditingController();

  void _showAddEditDialog([Product? product]) {
    final settings = ref.read(settingsProvider);
    final locale = settings.locale;
    final isEditing = product != null;
    final nameController = TextEditingController(text: product?.name ?? '');
    final barcodeController = TextEditingController(text: product?.barcode ?? '');
    final categoryController = TextEditingController(text: product?.category ?? 'Кава та Напої');
    final priceController = TextEditingController(text: product?.price.toString() ?? '');
    final costController = TextEditingController(text: product?.cost.toString() ?? '');
    final stockController = TextEditingController(text: product?.stockQuantity.toString() ?? '0');

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(isEditing ? I18n.tr('editProduct', locale) : I18n.tr('addProduct', locale)),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameController,
                decoration: InputDecoration(labelText: I18n.tr('productName', locale)),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: barcodeController,
                decoration: InputDecoration(labelText: I18n.tr('barcode', locale)),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: categoryController,
                decoration: InputDecoration(labelText: I18n.tr('category', locale)),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: priceController,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(labelText: '${I18n.tr("sellingPrice", locale)} (UAH base)'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextField(
                      controller: costController,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(labelText: I18n.tr('costPrice', locale)),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextField(
                controller: stockController,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(labelText: I18n.tr('stockQuantity', locale)),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(I18n.tr('cancel', locale)),
          ),
          ElevatedButton(
            onPressed: () async {
              final newProduct = Product(
                id: product?.id ?? const Uuid().v4(),
                name: nameController.text.trim(),
                barcode: barcodeController.text.trim(),
                category: categoryController.text.trim(),
                price: double.tryParse(priceController.text) ?? 0.0,
                cost: double.tryParse(costController.text) ?? 0.0,
                stockQuantity: double.tryParse(stockController.text) ?? 0.0,
                unit: product?.unit ?? 'pcs',
                isTaxable: true,
                colorHex: product?.colorHex ?? 'FF1E56A0',
              );

              await ref.read(catalogProvider.notifier).saveProduct(newProduct);
              if (mounted) Navigator.of(ctx).pop();
            },
            child: Text(I18n.tr('save', locale)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final catalog = ref.watch(catalogProvider);
    final settings = ref.watch(settingsProvider);
    final locale = settings.locale;

    return Scaffold(
      appBar: AppBar(
        title: Text(I18n.tr('inventory', locale)),
        actions: [
          FilledButton.icon(
            onPressed: () => _showAddEditDialog(),
            icon: const Icon(Icons.add),
            label: Text(I18n.tr('addProduct', locale)),
          ),
          const SizedBox(width: 16),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            // Filter Bar
            TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: I18n.tr('search', locale),
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchController.clear();
                          ref.read(catalogProvider.notifier).setSearchQuery('');
                        },
                      )
                    : null,
              ),
              onChanged: (val) {
                ref.read(catalogProvider.notifier).setSearchQuery(val);
              },
            ),
            const SizedBox(height: 16),
            // Product Table List
            Expanded(
              child: catalog.isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : catalog.filteredProducts.isEmpty
                      ? Center(child: Text(I18n.tr('noProductsFound', locale)))
                      : Card(
                          child: ListView.separated(
                            itemCount: catalog.filteredProducts.length,
                            separatorBuilder: (_, __) => const Divider(),
                            itemBuilder: (context, index) {
                              final product = catalog.filteredProducts[index];
                              final isLowStock = product.stockQuantity <= 15;

                              return ListTile(
                                leading: CircleAvatar(
                                  backgroundColor: Color(int.parse(product.colorHex ?? 'FF1E56A0', radix: 16)),
                                  child: Text(
                                    product.name.isNotEmpty ? product.name[0].toUpperCase() : 'P',
                                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                                  ),
                                ),
                                title: Row(
                                  children: [
                                    Text(product.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                                    const SizedBox(width: 8),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                      decoration: BoxDecoration(
                                        color: Colors.grey.shade200,
                                        borderRadius: BorderRadius.circular(4),
                                      ),
                                      child: Text(product.category, style: const TextStyle(fontSize: 11)),
                                    ),
                                  ],
                                ),
                                subtitle: Text(
                                  '${I18n.tr("barcode", locale)}: ${product.barcode.isNotEmpty ? product.barcode : "—"} • ${I18n.tr("costPrice", locale)}: ${CurrencyFormatter.format(product.cost, symbol: settings.currencySymbol)}',
                                ),
                                trailing: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Column(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      crossAxisAlignment: CrossAxisAlignment.end,
                                      children: [
                                        Text(
                                          CurrencyFormatter.format(product.price, symbol: settings.currencySymbol),
                                          style: TextStyle(
                                            fontSize: 16,
                                            fontWeight: FontWeight.bold,
                                            color: Theme.of(context).colorScheme.primary,
                                          ),
                                        ),
                                        Text(
                                          '${I18n.tr("stockLeft", locale)}: ${product.stockQuantity.toInt()} шт.',
                                          style: TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w600,
                                            color: isLowStock ? Colors.red : Colors.green,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(width: 12),
                                    IconButton(
                                      icon: const Icon(Icons.edit_outlined, color: Colors.blue),
                                      onPressed: () => _showAddEditDialog(product),
                                    ),
                                    IconButton(
                                      icon: const Icon(Icons.delete_outline, color: Colors.red),
                                      onPressed: () {
                                        ref.read(catalogProvider.notifier).deleteProduct(product.id);
                                      },
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                        ),
            ),
          ],
        ),
      ),
    );
  }
}
