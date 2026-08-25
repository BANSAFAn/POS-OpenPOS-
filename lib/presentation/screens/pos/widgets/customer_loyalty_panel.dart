import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/i18n.dart';
import '../../../providers/cart_provider.dart';
import '../../../providers/customer_provider.dart';
import '../../../providers/settings_provider.dart';

class CustomerLoyaltyPanel extends ConsumerStatefulWidget {
  const CustomerLoyaltyPanel({super.key});

  @override
  ConsumerState<CustomerLoyaltyPanel> createState() => _CustomerLoyaltyPanelState();
}

class _CustomerLoyaltyPanelState extends ConsumerState<CustomerLoyaltyPanel> {
  final TextEditingController _searchController = TextEditingController();
  bool _isSearching = false;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _handleSearch() async {
    final query = _searchController.text.trim();
    if (query.isEmpty) return;

    setState(() => _isSearching = true);
    final customer = await ref.read(customerProvider.notifier).searchAndAttachCustomer(query);
    setState(() => _isSearching = false);

    if (customer == null && mounted) {
      final locale = ref.read(settingsProvider).locale;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(I18n.tr('noCustomer', locale))),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final cart = ref.watch(cartProvider);
    final settings = ref.watch(settingsProvider);
    final locale = settings.locale;
    final customer = cart.customer;

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      color: customer != null ? Colors.amber.shade50 : Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: BorderSide(
          color: customer != null ? Colors.amber.shade300 : Colors.grey.shade300,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(10.0),
        child: customer == null
            ? Row(
                children: [
                  const Icon(Icons.card_membership, color: Colors.indigo, size: 22),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: _searchController,
                      decoration: InputDecoration(
                        isDense: true,
                        hintText: I18n.tr('customerPhoneOrCard', locale),
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                        contentPadding: const EdgeInsets.symmetric(vertical: 8),
                      ),
                      onSubmitted: (_) => _handleSearch(),
                    ),
                  ),
                  _isSearching
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : TextButton.icon(
                          onPressed: _handleSearch,
                          icon: const Icon(Icons.qr_code_scanner, size: 18),
                          label: Text(I18n.tr('findCustomer', locale)),
                        ),
                ],
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.stars, color: Colors.amber.shade800, size: 20),
                          const SizedBox(width: 6),
                          Text(
                            customer.name,
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: Colors.amber.shade200,
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              customer.tier.name.toUpperCase(),
                              style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold),
                            ),
                          ),
                        ],
                      ),
                      IconButton(
                        icon: const Icon(Icons.close, size: 18, color: Colors.grey),
                        tooltip: I18n.tr('detachCustomer', locale),
                        onPressed: () => ref.read(cartProvider.notifier).detachCustomer(),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '${I18n.tr("discount", locale)}: ${customer.personalDiscountPercent.toInt()}% • ${I18n.tr("bonuses", locale)}: ${CurrencyFormatter.format(customer.bonusBalance, symbol: settings.currencySymbol)}',
                        style: TextStyle(fontSize: 12, color: Colors.grey.shade800),
                      ),
                      if (customer.bonusBalance > 0 && cart.bonusesToRedeem == 0)
                        InkWell(
                          onTap: () {
                            ref.read(cartProvider.notifier).setBonusesToRedeem(customer.bonusBalance);
                          },
                          child: Text(
                            '${I18n.tr("redeemBonuses", locale)} (-${CurrencyFormatter.format(customer.bonusBalance, symbol: settings.currencySymbol)})',
                            style: const TextStyle(
                              fontSize: 12,
                              color: Colors.green,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        )
                      else if (cart.bonusesToRedeem > 0)
                        InkWell(
                          onTap: () => ref.read(cartProvider.notifier).setBonusesToRedeem(0),
                          child: Text(
                            '${I18n.tr("bonuses", locale)} (-${CurrencyFormatter.format(cart.bonusesToRedeem, symbol: settings.currencySymbol)}) [${I18n.tr("cancel", locale)}]',
                            style: const TextStyle(fontSize: 12, color: Colors.red, fontWeight: FontWeight.bold),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
      ),
    );
  }
}
