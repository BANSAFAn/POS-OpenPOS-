import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../domain/entities/sale_transaction.dart';
import '../../../providers/sales_provider.dart';
import '../../../providers/settings_provider.dart';
import '../../../providers/auth_provider.dart';
import '../../../widgets/manager_override_dialog.dart';
import '../../../widgets/receipt_preview_dialog.dart';

class RefundDialog extends ConsumerStatefulWidget {
  const RefundDialog({super.key});

  @override
  ConsumerState<RefundDialog> createState() => _RefundDialogState();
}

class _RefundDialogState extends ConsumerState<RefundDialog> {
  final TextEditingController _receiptNumberController = TextEditingController();
  final TextEditingController _reasonController = TextEditingController(text: 'Повернення товару клієнтом');
  SaleTransaction? _foundSale;
  final Set<int> _selectedItemIndices = {};
  bool _isSearching = false;
  bool _isProcessing = false;
  String _refundMethod = 'cash'; // 'cash' or 'card'

  @override
  void dispose() {
    _receiptNumberController.dispose();
    _reasonController.dispose();
    super.dispose();
  }

  Future<void> _searchReceipt() async {
    final query = _receiptNumberController.text.trim();
    if (query.isEmpty) return;

    setState(() {
      _isSearching = true;
      _foundSale = null;
      _selectedItemIndices.clear();
    });

    final sale = await ref.read(salesProvider.notifier).findSaleByReceiptNumber(query);

    setState(() {
      _isSearching = false;
      _foundSale = sale;
      if (sale != null) {
        _refundMethod = sale.paymentMethod;
        // Select all items by default
        _selectedItemIndices.addAll(List.generate(sale.items.length, (i) => i));
      }
    });

    if (sale == null && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Чек не знайдено. Перевірте номер чека!')),
      );
    }
  }

  Future<void> _executeRefund() async {
    if (_foundSale == null || _selectedItemIndices.isEmpty) return;

    final user = ref.read(authProvider).currentUser;
    // Refunds require senior / manager approval
    if (user == null || !user.isManager) {
      final approved = await ManagerOverrideDialog.requestApproval(context, 'Повернення чека ${_foundSale!.receiptNumber}');
      if (approved == null) return;
    }

    final itemsToRefund = _selectedItemIndices.map((i) => _foundSale!.items[i]).toList();

    setState(() => _isProcessing = true);

    try {
      final refundReceipt = await ref.read(salesProvider.notifier).processRefund(
            originalSale: _foundSale!,
            itemsToRefund: itemsToRefund,
            refundPaymentMethod: _refundMethod,
            reason: _reasonController.text.trim(),
          );

      if (mounted) {
        Navigator.of(context).pop();
        final settings = ref.read(settingsProvider);
        showDialog(
          context: context,
          builder: (_) => ReceiptPreviewDialog(sale: refundReceipt, settings: settings),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Помилка повернення: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsProvider);

    final selectedRefundTotal = _foundSale == null
        ? 0.0
        : _selectedItemIndices.fold(0.0, (sum, i) => sum + _foundSale!.items[i].totalPrice);

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Container(
        width: 520,
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Row(
                  children: [
                    Icon(Icons.assignment_return_outlined, color: Colors.deepOrange, size: 24),
                    SizedBox(width: 8),
                    Text('Повернення товару / Чек повернення', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  ],
                ),
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
            const Divider(),
            const SizedBox(height: 8),
            // Search receipt field
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _receiptNumberController,
                    decoration: const InputDecoration(
                      hintText: 'Введіть номер чека (наприклад, CHK-260823-0001 або 0001)...',
                      prefixIcon: Icon(Icons.search),
                    ),
                    onSubmitted: (_) => _searchReceipt(),
                  ),
                ),
                const SizedBox(width: 8),
                FilledButton.icon(
                  icon: const Icon(Icons.search),
                  label: const Text('Знайти'),
                  onPressed: _isSearching ? null : _searchReceipt,
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (_foundSale != null) ...[
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Чек знайдено: ${_foundSale!.receiptNumber}', style: const TextStyle(fontWeight: FontWeight.bold)),
                    Text('Касир: ${_foundSale!.cashierName} • Дата: ${_foundSale!.createdAt.toString().substring(0, 19)} • Оплата: ${_foundSale!.paymentMethod.toUpperCase()}'),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              const Text('Оберіть товари для повернення:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
              const SizedBox(height: 6),
              ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 180),
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: _foundSale!.items.length,
                  itemBuilder: (ctx, i) {
                    final item = _foundSale!.items[i];
                    final isChecked = _selectedItemIndices.contains(i);
                    return CheckboxListTile(
                      value: isChecked,
                      title: Text(item.productName, style: const TextStyle(fontSize: 14)),
                      subtitle: Text('${item.quantity.toInt()} шт. x ${CurrencyFormatter.format(item.unitPrice, symbol: settings.currencySymbol)}'),
                      secondary: Text(CurrencyFormatter.format(item.totalPrice, symbol: settings.currencySymbol), style: const TextStyle(fontWeight: FontWeight.bold)),
                      onChanged: (val) {
                        setState(() {
                          if (val == true) {
                            _selectedItemIndices.add(i);
                          } else {
                            _selectedItemIndices.remove(i);
                          }
                        });
                      },
                    );
                  },
                ),
              ),
              const Divider(),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Сума до повернення:', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
                  Text(
                    CurrencyFormatter.format(selectedRefundTotal, symbol: settings.currencySymbol),
                    style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.deepOrange),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  const Text('Спосіб видачі коштів: ', style: TextStyle(fontSize: 13)),
                  ChoiceChip(
                    label: const Text('Готівка'),
                    selected: _refundMethod == 'cash',
                    onSelected: (_) => setState(() => _refundMethod = 'cash'),
                  ),
                  const SizedBox(width: 8),
                  ChoiceChip(
                    label: const Text('На картку (термінал)'),
                    selected: _refundMethod == 'card',
                    onSelected: (_) => setState(() => _refundMethod = 'card'),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.deepOrange,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                icon: const Icon(Icons.check_circle_outline, color: Colors.white),
                label: _isProcessing
                    ? const CircularProgressIndicator(color: Colors.white)
                    : const Text('Провести чек повернення', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                onPressed: _isProcessing || _selectedItemIndices.isEmpty ? null : _executeRefund,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
