import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/i18n.dart';
import '../../../../core/services/payment_terminal_service.dart';
import '../../../providers/cart_provider.dart';
import '../../../providers/sales_provider.dart';
import '../../../providers/customer_provider.dart';
import '../../../providers/settings_provider.dart';
import '../../../widgets/receipt_preview_dialog.dart';

class CheckoutDialog extends ConsumerStatefulWidget {
  const CheckoutDialog({super.key});

  @override
  ConsumerState<CheckoutDialog> createState() => _CheckoutDialogState();
}

class _CheckoutDialogState extends ConsumerState<CheckoutDialog> {
  String _selectedMethod = 'cash';
  late TextEditingController _tenderedController;
  bool _isProcessing = false;
  String _terminalStatusText = '';

  @override
  void initState() {
    super.initState();
    final cart = ref.read(cartProvider);
    final settings = ref.read(settingsProvider);
    final totalConverted = CurrencyFormatter.convertFromUah(cart.totalAmount, settings.currencySymbol);
    _tenderedController = TextEditingController(text: totalConverted.toStringAsFixed(2));
  }

  @override
  void dispose() {
    _tenderedController.dispose();
    super.dispose();
  }

  Future<void> _processTransaction() async {
    final cart = ref.read(cartProvider);
    final settings = ref.read(settingsProvider);
    final rate = CurrencyFormatter.exchangeRatesToUah[settings.currencySymbol] ?? 1.0;
    final totalInSelectedCurrency = CurrencyFormatter.convertFromUah(cart.totalAmount, settings.currencySymbol);
    final tenderedInSelectedCurrency = double.tryParse(_tenderedController.text) ?? totalInSelectedCurrency;

    if (_selectedMethod == 'cash' && (tenderedInSelectedCurrency + 0.001) < totalInSelectedCurrency) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Внесена сума (${tenderedInSelectedCurrency.toStringAsFixed(2)} ${settings.currencySymbol}) менша за суму до сплати (${totalInSelectedCurrency.toStringAsFixed(2)} ${settings.currencySymbol})!',
          ),
        ),
      );
      return;
    }

    setState(() {
      _isProcessing = true;
      _terminalStatusText = 'Ініціалізація транзакції...';
    });

    String? cardMask;
    try {
      if (_selectedMethod == 'card') {
        // AUTOMATED BANK POS TERMINAL WORKFLOW
        final terminalRes = await PaymentTerminalService.processTerminalPayment(
          amount: cart.totalAmount,
          currencySymbol: settings.currencySymbol,
          protocol: TerminalProtocol.simulator,
          onStatusUpdate: (status) {
            if (mounted) {
              setState(() {
                _terminalStatusText = status;
              });
            }
          },
        );

        if (!terminalRes.isSuccess) {
          throw Exception(terminalRes.responseMessage);
        }
        cardMask = terminalRes.cardMask;
      }

      // Convert tendered from selected currency back to base UAH for accurate storage
      final tenderedInBaseUah = tenderedInSelectedCurrency / rate;

      final sale = await ref.read(salesProvider.notifier).processSale(
            paymentMethod: _selectedMethod,
            tenderedAmount: _selectedMethod == 'cash' ? tenderedInBaseUah : cart.totalAmount,
            cardLast4: cardMask,
          );

      if (cart.customer != null) {
        await ref.read(customerProvider.notifier).recordLoyaltyTransaction(
              cart.customer!,
              cart.bonusesToRedeem,
              sale.totalAmount,
            );
      }

      if (mounted) {
        Navigator.of(context).pop();
        showDialog(
          context: context,
          barrierDismissible: false,
          builder: (_) => ReceiptPreviewDialog(sale: sale, settings: settings),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Помилка оплати: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isProcessing = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final cart = ref.watch(cartProvider);
    final settings = ref.watch(settingsProvider);
    final locale = settings.locale;

    // Total in active selected currency (e.g. Br, $, €, zł, ₸, ₴)
    final totalInSelectedCurrency = CurrencyFormatter.convertFromUah(cart.totalAmount, settings.currencySymbol);
    final tenderedInSelectedCurrency = double.tryParse(_tenderedController.text) ?? totalInSelectedCurrency;
    final changeInSelectedCurrency = (tenderedInSelectedCurrency - totalInSelectedCurrency).clamp(0.0, double.infinity);

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Container(
        width: 500,
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    const Icon(Icons.point_of_sale, color: Colors.blue),
                    const SizedBox(width: 8),
                    Text(
                      I18n.tr('payTitle', locale),
                      style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: _isProcessing ? null : () => Navigator.of(context).pop(),
                ),
              ],
            ),
            const Divider(),
            const SizedBox(height: 8),
            // Total display banner
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('${I18n.tr("total", locale)}:', style: const TextStyle(fontSize: 16)),
                      Text(
                        CurrencyFormatter.format(cart.totalAmount, symbol: settings.currencySymbol),
                        style: TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.w900,
                          color: Theme.of(context).colorScheme.primary,
                        ),
                      ),
                    ],
                  ),
                  if (cart.bonusesToRedeem > 0)
                    Padding(
                      padding: const EdgeInsets.only(top: 6.0),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('Списано бонусів клієнта:', style: TextStyle(color: Colors.green, fontSize: 13)),
                          Text(
                            '-${CurrencyFormatter.format(cart.bonusesToRedeem, symbol: settings.currencySymbol)}',
                            style: const TextStyle(color: Colors.green, fontWeight: FontWeight.bold, fontSize: 14),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            // Payment method selector
            Row(
              children: [
                Expanded(
                  child: ChoiceChip(
                    avatar: const Icon(Icons.credit_card, size: 18),
                    label: Text(I18n.tr('terminal', locale)),
                    selected: _selectedMethod == 'card',
                    onSelected: _isProcessing ? null : (_) => setState(() => _selectedMethod = 'card'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: ChoiceChip(
                    avatar: const Icon(Icons.money, size: 18),
                    label: Text(I18n.tr('cash', locale)),
                    selected: _selectedMethod == 'cash',
                    onSelected: _isProcessing ? null : (_) => setState(() => _selectedMethod = 'cash'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: ChoiceChip(
                    avatar: const Icon(Icons.qr_code, size: 18),
                    label: Text(I18n.tr('qr', locale)),
                    selected: _selectedMethod == 'qr',
                    onSelected: _isProcessing ? null : (_) => setState(() => _selectedMethod = 'qr'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            if (_selectedMethod == 'card') ...[
              // BANK POS TERMINAL FLOW
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.blue.shade50,
                  border: Border.all(color: Colors.blue.shade200),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Column(
                  children: [
                    const Icon(Icons.contactless, size: 48, color: Colors.blue),
                    const SizedBox(height: 10),
                    const Text(
                      'Банківський POS-термінал',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Касир НЕ запитує номер картки. Сума автоматично надсилається на термінал. Клієнт прикладає картку або смартфон (Apple Pay / Google Pay).',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 12, color: Colors.black87),
                    ),
                    if (_isProcessing) ...[
                      const SizedBox(height: 14),
                      const LinearProgressIndicator(),
                      const SizedBox(height: 10),
                      Text(
                        _terminalStatusText,
                        style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.blue, fontSize: 13),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ],
                ),
              ),
            ] else if (_selectedMethod == 'cash') ...[
              TextField(
                controller: _tenderedController,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: '${I18n.tr("tendered", locale)} (${settings.currencySymbol})',
                  prefixIcon: const Icon(Icons.payments),
                ),
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: 10),
              // Smart currency denominations based on total in active currency
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    totalInSelectedCurrency,
                    (totalInSelectedCurrency * 1.5).ceilToDouble(),
                    (totalInSelectedCurrency * 2.0).ceilToDouble(),
                    50.0,
                    100.0,
                    200.0,
                    500.0,
                  ].where((amt) => amt >= totalInSelectedCurrency * 0.9).toSet().map((amt) {
                    return Padding(
                      padding: const EdgeInsets.only(right: 6.0),
                      child: ActionChip(
                        label: Text('${amt.toStringAsFixed(2)} ${settings.currencySymbol}'),
                        onPressed: () {
                          setState(() {
                            _tenderedController.text = amt.toStringAsFixed(2);
                          });
                        },
                      ),
                    );
                  }).toList(),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('${I18n.tr("change", locale)}:', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                  Text(
                    '${changeInSelectedCurrency.toStringAsFixed(2)} ${settings.currencySymbol}',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: changeInSelectedCurrency > 0 ? Colors.green.shade800 : Colors.black87,
                    ),
                  ),
                ],
              ),
            ] else ...[
              Container(
                padding: const EdgeInsets.all(16),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.grey.shade300),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Column(
                  children: [
                    Icon(Icons.qr_code_2, size: 64, color: Colors.blueGrey),
                    SizedBox(height: 8),
                    Text('Покупець сканує QR-код терміналу для швидкої оплати'),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: _isProcessing ? null : _processTransaction,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.green.shade700,
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
              child: _isProcessing
                  ? const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                        ),
                        SizedBox(width: 12),
                        Text('Зв\'язок з банком...', style: TextStyle(fontSize: 16, color: Colors.white)),
                      ],
                    )
                  : Text(
                      _selectedMethod == 'card' ? I18n.tr('sendToTerminal', locale) : I18n.tr('payConfirm', locale),
                      style: const TextStyle(fontSize: 18, color: Colors.white, fontWeight: FontWeight.bold),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
