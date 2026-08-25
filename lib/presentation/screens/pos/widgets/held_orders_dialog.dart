import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../providers/held_orders_provider.dart';
import '../../../providers/settings_provider.dart';

class HeldOrdersDialog extends ConsumerWidget {
  const HeldOrdersDialog({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final heldOrders = ref.watch(heldOrdersProvider);
    final settings = ref.watch(settingsProvider);

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Container(
        width: 480,
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    const Icon(Icons.pause_circle_outline, color: Colors.indigo, size: 24),
                    const SizedBox(width: 8),
                    Text(
                      'Відкладені чеки (${heldOrders.length})',
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
            const Divider(),
            if (heldOrders.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 32),
                child: Center(
                  child: Column(
                    children: [
                      Icon(Icons.inventory_2_outlined, size: 48, color: Colors.grey),
                      SizedBox(height: 8),
                      Text('Немає відкладених чеків', style: TextStyle(color: Colors.grey)),
                    ],
                  ),
                ),
              )
            else
              ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 360),
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: heldOrders.length,
                  separatorBuilder: (_, __) => const Divider(),
                  itemBuilder: (context, index) {
                    final order = heldOrders[index];
                    return ListTile(
                      leading: CircleAvatar(
                        backgroundColor: Colors.indigo.shade50,
                        child: Text(
                          '${order.items.length}',
                          style: TextStyle(color: Colors.indigo.shade800, fontWeight: FontWeight.bold),
                        ),
                      ),
                      title: Text(order.title, style: const TextStyle(fontWeight: FontWeight.bold)),
                      subtitle: Text(
                        'Клієнт: ${order.customer?.name ?? "Звичайний"} • Сума: ${CurrencyFormatter.format(order.totalAmount, symbol: settings.currencySymbol)}',
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          FilledButton.icon(
                            icon: const Icon(Icons.play_arrow, size: 16),
                            label: const Text('Відновити'),
                            onPressed: () {
                              ref.read(heldOrdersProvider.notifier).restoreOrder(order.id);
                              Navigator.of(context).pop();
                            },
                          ),
                          IconButton(
                            icon: const Icon(Icons.delete_outline, color: Colors.red),
                            onPressed: () {
                              ref.read(heldOrdersProvider.notifier).deleteOrder(order.id);
                            },
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }
}
