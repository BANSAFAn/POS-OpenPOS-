import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/i18n.dart';
import '../../../providers/cart_provider.dart';
import '../../../providers/settings_provider.dart';
import '../../../providers/shift_provider.dart';
import 'checkout_dialog.dart';
import 'customer_loyalty_panel.dart';

class CartPanel extends ConsumerWidget {
  const CartPanel({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cart = ref.watch(cartProvider);
    final settings = ref.watch(settingsProvider);
    final shiftState = ref.watch(shiftProvider);
    final isShiftOpen = shiftState.value != null;
    final theme = Theme.of(context);

    return Container(
      decoration: BoxDecoration(
        color: theme.cardColor,
        border: Border(left: BorderSide(color: Colors.grey.shade300)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    const Icon(Icons.shopping_cart_outlined),
                    const SizedBox(width: 8),
                    Text(
                      '${I18n.tr("currentCart", settings.locale)} (${cart.totalItemsCount})',
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
                if (cart.items.isNotEmpty)
                  IconButton(
                    icon: const Icon(Icons.delete_sweep, color: Colors.red),
                    tooltip: 'Очистити',
                    onPressed: () => ref.read(cartProvider.notifier).clearCart(),
                  ),
              ],
            ),
          ),
          // Customer Loyalty Scan & Profile
          const CustomerLoyaltyPanel(),
          const Divider(height: 1),
          Expanded(
            child: cart.items.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.remove_shopping_cart, size: 48, color: Colors.grey),
                        const SizedBox(height: 8),
                        Text(I18n.tr('emptyCart', settings.locale), style: const TextStyle(color: Colors.grey)),
                      ],
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.all(12),
                    itemCount: cart.items.length,
                    separatorBuilder: (_, __) => const Divider(height: 12),
                    itemBuilder: (context, index) {
                      final item = cart.items[index];
                      return Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  item.product.name,
                                  style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                                ),
                                Text(
                                  CurrencyFormatter.format(item.unitPrice, symbol: settings.currencySymbol),
                                  style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                                ),
                              ],
                            ),
                          ),
                          Row(
                            children: [
                              IconButton(
                                icon: const Icon(Icons.remove_circle_outline, size: 20),
                                onPressed: () {
                                  ref.read(cartProvider.notifier).updateQuantity(
                                        item.product.id,
                                        item.quantity - 1,
                                      );
                                },
                              ),
                              Text(
                                '${item.quantity.toInt()}',
                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                              ),
                              IconButton(
                                icon: const Icon(Icons.add_circle_outline, size: 20),
                                onPressed: () {
                                  ref.read(cartProvider.notifier).updateQuantity(
                                        item.product.id,
                                        item.quantity + 1,
                                      );
                                },
                              ),
                            ],
                          ),
                          const SizedBox(width: 8),
                          Text(
                            CurrencyFormatter.format(item.totalPrice, symbol: settings.currencySymbol),
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                          ),
                        ],
                      );
                    },
                  ),
          ),
          const Divider(height: 1),
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('${I18n.tr("subtotal", settings.locale)}:'),
                    Text(CurrencyFormatter.format(cart.subtotal, symbol: settings.currencySymbol)),
                  ],
                ),
                if (cart.totalDiscountAmount > 0)
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('${I18n.tr("discount", settings.locale)}:', style: const TextStyle(color: Colors.red)),
                      Text(
                        '-${CurrencyFormatter.format(cart.totalDiscountAmount, symbol: settings.currencySymbol)}',
                        style: const TextStyle(color: Colors.red),
                      ),
                    ],
                  ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('${I18n.tr("tax", settings.locale)} (${settings.taxRate.toStringAsFixed(0)}%):'),
                    Text(CurrencyFormatter.format(cart.taxAmount, symbol: settings.currencySymbol)),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '${I18n.tr("total", settings.locale)}:',
                      style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                    ),
                    Text(
                      CurrencyFormatter.format(cart.totalAmount, symbol: settings.currencySymbol),
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w900,
                        color: theme.colorScheme.primary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                ElevatedButton.icon(
                  onPressed: (!isShiftOpen || cart.items.isEmpty)
                      ? null
                      : () {
                          showDialog(
                            context: context,
                            builder: (_) => const CheckoutDialog(),
                          );
                        },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: isShiftOpen ? Colors.green.shade600 : Colors.grey,
                    padding: const EdgeInsets.symmetric(vertical: 18),
                  ),
                  icon: Icon(isShiftOpen ? Icons.payment : Icons.lock_clock, size: 24),
                  label: Text(
                    isShiftOpen ? I18n.tr('checkout', settings.locale) : 'ЗМІНА ЗАКРИТА',
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
