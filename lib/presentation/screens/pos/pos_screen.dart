import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/utils/i18n.dart';
import '../../providers/catalog_provider.dart';
import '../../providers/cart_provider.dart';
import '../../providers/held_orders_provider.dart';
import '../../providers/settings_provider.dart';
import '../../providers/shift_provider.dart';
import 'widgets/product_card.dart';
import 'widgets/category_selector.dart';
import 'widgets/cart_panel.dart';
import 'widgets/cash_operation_dialog.dart';
import 'widgets/held_orders_dialog.dart';
import 'widgets/refund_dialog.dart';
import 'widgets/shift_dialogs.dart';
import '../../widgets/app_logs_dialog.dart';

class PosScreen extends ConsumerStatefulWidget {
  const PosScreen({super.key});

  @override
  ConsumerState<PosScreen> createState() => _PosScreenState();
}

class _PosScreenState extends ConsumerState<PosScreen> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(catalogProvider.notifier).loadCatalog();
      ref.read(shiftProvider.notifier).loadActiveShift();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _handleProductTap(product, bool isShiftOpen, String locale) {
    if (!isShiftOpen) {
      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          icon: const Icon(Icons.lock_outline, size: 40, color: Colors.orange),
          title: Text(I18n.tr('shiftClosedDialogTitle', locale)),
          content: Text(I18n.tr('shiftClosedDialogDesc', locale)),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: Text(I18n.tr('cancel', locale)),
            ),
            FilledButton.icon(
              icon: const Icon(Icons.wb_sunny_outlined),
              label: Text(I18n.tr('openShift', locale)),
              style: FilledButton.styleFrom(backgroundColor: Colors.green.shade700),
              onPressed: () {
                Navigator.of(ctx).pop();
                showDialog(
                  context: context,
                  builder: (_) => const OpenShiftDialog(),
                );
              },
            ),
          ],
        ),
      );
      return;
    }

    ref.read(cartProvider.notifier).addProduct(product);
  }

  @override
  Widget build(BuildContext context) {
    final catalogState = ref.watch(catalogProvider);
    final cartState = ref.watch(cartProvider);
    final heldOrders = ref.watch(heldOrdersProvider);
    final settings = ref.watch(settingsProvider);
    final shiftState = ref.watch(shiftProvider);
    final activeShift = shiftState.value;
    final isShiftOpen = activeShift != null;
    final locale = settings.locale;

    return Scaffold(
      body: Row(
        children: [
          // Left: Catalog and quick products
          Expanded(
            flex: 6,
            child: Column(
              children: [
                // Top Action Toolbar
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: Theme.of(context).cardColor,
                    border: Border(bottom: BorderSide(color: Colors.grey.shade200)),
                  ),
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        // Shift status button
                        if (isShiftOpen)
                          FilledButton.tonalIcon(
                            style: FilledButton.styleFrom(backgroundColor: Colors.green.shade50),
                            icon: const Icon(Icons.wb_sunny, size: 16, color: Colors.green),
                            label: Text(
                              '#${activeShift.shiftNumber} (${I18n.tr("statusCompleted", locale)})',
                              style: TextStyle(color: Colors.green.shade900, fontWeight: FontWeight.bold, fontSize: 13),
                            ),
                            onPressed: () {
                              showDialog(
                                context: context,
                                builder: (_) => CloseShiftDialog(currentShift: activeShift),
                              );
                            },
                          )
                        else
                          FilledButton.icon(
                            style: FilledButton.styleFrom(backgroundColor: Colors.red.shade800),
                            icon: const Icon(Icons.lock_open, size: 16),
                            label: Text(I18n.tr('openShift', locale)),
                            onPressed: () {
                              showDialog(
                                context: context,
                                builder: (_) => const OpenShiftDialog(),
                              );
                            },
                          ),
                        const SizedBox(width: 8),
                        // Park / Hold Cart
                        OutlinedButton.icon(
                          icon: const Icon(Icons.pause_circle_outline, size: 18),
                          label: Text(I18n.tr('parkCart', locale)),
                          onPressed: !isShiftOpen || cartState.items.isEmpty
                              ? null
                              : () {
                                  final success = ref.read(heldOrdersProvider.notifier).parkCurrentCart();
                                  if (success) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(content: Text('Чек успішно відкладено!')),
                                    );
                                  }
                                },
                        ),
                        const SizedBox(width: 8),
                        // Held orders
                        OutlinedButton.icon(
                          icon: Badge(
                            label: Text('${heldOrders.length}'),
                            isLabelVisible: heldOrders.isNotEmpty,
                            child: const Icon(Icons.folder_open, size: 18),
                          ),
                          label: Text('${I18n.tr("heldOrders", locale)} (${heldOrders.length})'),
                          onPressed: !isShiftOpen
                              ? null
                              : () {
                                  showDialog(
                                    context: context,
                                    builder: (_) => const HeldOrdersDialog(),
                                  );
                                },
                        ),
                        const SizedBox(width: 8),
                        // Refund
                        OutlinedButton.icon(
                          icon: const Icon(Icons.assignment_return_outlined, size: 18, color: Colors.deepOrange),
                          label: Text(I18n.tr('refund', locale)),
                          onPressed: !isShiftOpen
                              ? null
                              : () {
                                  showDialog(
                                    context: context,
                                    builder: (_) => const RefundDialog(),
                                  );
                                },
                        ),
                        const SizedBox(width: 8),
                        // Cash Operations
                        FilledButton.tonalIcon(
                          icon: const Icon(Icons.account_balance_wallet_outlined, size: 18),
                          label: Text(I18n.tr('cashOps', locale)),
                          onPressed: !isShiftOpen
                              ? null
                              : () {
                                  showDialog(
                                    context: context,
                                    builder: (_) => const CashOperationDialog(),
                                  );
                                },
                        ),
                        const SizedBox(width: 8),
                        // Logs
                        IconButton(
                          icon: const Icon(Icons.history_edu, color: Colors.indigo),
                          tooltip: I18n.tr('diagnostics', locale),
                          onPressed: () {
                            showDialog(
                              context: context,
                              builder: (_) => const AppLogsDialog(),
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                ),

                // Shift Closed Warning Banner
                if (!isShiftOpen)
                  Container(
                    width: double.infinity,
                    color: Colors.red.shade50,
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                    child: Row(
                      children: [
                        Icon(Icons.lock_clock, color: Colors.red.shade700),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            I18n.tr('shiftClosedBanner', locale),
                            style: TextStyle(color: Colors.red.shade900, fontWeight: FontWeight.bold, fontSize: 13),
                          ),
                        ),
                        FilledButton.icon(
                          style: FilledButton.styleFrom(backgroundColor: Colors.red.shade800),
                          icon: const Icon(Icons.play_arrow, size: 16),
                          label: Text(I18n.tr('openShift', locale)),
                          onPressed: () {
                            showDialog(
                              context: context,
                              builder: (_) => const OpenShiftDialog(),
                            );
                          },
                        ),
                      ],
                    ),
                  ),

                // Search Bar
                Padding(
                  padding: const EdgeInsets.all(12.0),
                  child: Row(
                    children: [
                      Expanded(
                        child: TextField(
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
                      ),
                      const SizedBox(width: 8),
                      IconButton.filled(
                        icon: const Icon(Icons.qr_code_scanner),
                        tooltip: 'Сканер',
                        onPressed: () {
                          if (!isShiftOpen) {
                            _handleProductTap(null, false, locale);
                          } else {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Сканер активний. Зчитуйте штрихкод...')),
                            );
                          }
                        },
                      ),
                    ],
                  ),
                ),
                // Category Filter
                CategorySelector(
                  categories: catalogState.categories,
                  selectedCategory: catalogState.selectedCategory,
                  onSelectCategory: (cat) {
                    ref.read(catalogProvider.notifier).setSelectedCategory(cat);
                  },
                ),
                const SizedBox(height: 8),
                // Product Grid
                Expanded(
                  child: catalogState.isLoading
                      ? const Center(child: CircularProgressIndicator())
                      : catalogState.filteredProducts.isEmpty
                          ? Center(child: Text(I18n.tr('noProductsFound', locale)))
                          : GridView.builder(
                              padding: const EdgeInsets.all(12),
                              gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                                maxCrossAxisExtent: 220,
                                childAspectRatio: 1.1,
                                crossAxisSpacing: 12,
                                mainAxisSpacing: 12,
                              ),
                              itemCount: catalogState.filteredProducts.length,
                              itemBuilder: (context, index) {
                                final product = catalogState.filteredProducts[index];
                                return Opacity(
                                  opacity: isShiftOpen ? 1.0 : 0.6,
                                  child: ProductCard(
                                    product: product,
                                    currencySymbol: settings.currencySymbol,
                                    onTap: () => _handleProductTap(product, isShiftOpen, locale),
                                  ),
                                );
                              },
                            ),
                ),
              ],
            ),
          ),
          // Right: Cart Panel
          const Expanded(
            flex: 4,
            child: CartPanel(),
          ),
        ],
      ),
    );
  }
}
