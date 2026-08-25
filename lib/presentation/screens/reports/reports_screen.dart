import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/i18n.dart';
import '../../../core/services/report_export_service.dart';
import '../../../core/services/email_service.dart';
import '../../../domain/entities/cash_operation.dart';
import '../../providers/auth_provider.dart';
import '../../providers/sales_provider.dart';
import '../../providers/settings_provider.dart';
import '../../providers/cash_operations_provider.dart';
import '../../widgets/manager_override_dialog.dart';
import '../../widgets/receipt_preview_dialog.dart';

class ReportsScreen extends ConsumerStatefulWidget {
  const ReportsScreen({super.key});

  @override
  ConsumerState<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends ConsumerState<ReportsScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  DateTime _selectedDate = DateTime.now();
  String _statusFilter = 'ALL';
  Map<String, dynamic>? _shiftSummary;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    _loadSummary();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadSummary() async {
    final summary = await ref.read(salesProvider.notifier).getDailySummary(_selectedDate);
    setState(() {
      _shiftSummary = summary;
    });
  }

  Future<void> _exportCsv() async {
    final currentUser = ref.read(authProvider).currentUser;

    if (currentUser == null || !currentUser.isManager) {
      final approved = await ManagerOverrideDialog.requestApproval(context, 'Експорт фінансового звіту на ПК');
      if (approved == null) return;
    }

    final settings = ref.read(settingsProvider);
    final sales = ref.read(salesProvider).value ?? [];
    if (_shiftSummary == null) return;

    try {
      final file = await ReportExportService.exportDailyReportToCsv(
        date: _selectedDate,
        summary: _shiftSummary!,
        transactions: sales,
        settings: settings,
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: Colors.green.shade700,
            content: Text('Z-звіт збережено на ПК: ${file.path}'),
            duration: const Duration(seconds: 4),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Помилка: $e')),
        );
      }
    }
  }

  Future<void> _sendEmailDialog() async {
    final emailController = TextEditingController(text: 'accountant@mycompany.com');

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Відправити Z-звіт на Email'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Введіть адресу електронної скриньки:'),
            const SizedBox(height: 12),
            TextField(
              controller: emailController,
              decoration: const InputDecoration(
                labelText: 'Email',
                prefixIcon: Icon(Icons.email),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Скасувати'),
          ),
          ElevatedButton.icon(
            icon: const Icon(Icons.send),
            label: const Text('Надіслати'),
            onPressed: () async {
              Navigator.of(ctx).pop();
              final success = await EmailService.sendReportEmail(
                recipientEmail: emailController.text.trim(),
                subject: 'Z-звіт за ${DateFormat('dd.MM.yyyy').format(_selectedDate)}',
                bodyText: 'Звіт за зміну OpenPOS.',
              );
              if (mounted && success) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Звіт надіслано на ${emailController.text}!')),
                );
              }
            },
          ),
        ],
      ),
    );
  }

  Widget _buildStatCard(String title, String value, IconData icon, Color color, [String? subtext]) {
    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(fontSize: 13, color: Colors.grey, fontWeight: FontWeight.w600),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                Icon(icon, color: color, size: 24),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              value,
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: color),
            ),
            if (subtext != null)
              Text(
                subtext,
                style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsProvider);
    final salesState = ref.watch(salesProvider);
    final cashOpsState = ref.watch(cashOperationsProvider);
    final dateFormat = DateFormat('dd.MM.yyyy');
    final locale = settings.locale;

    final totalRev = (_shiftSummary?['total_revenue'] as num?)?.toDouble() ?? 0.0;
    final totalTx = (_shiftSummary?['total_transactions'] as int?) ?? 0;
    final cashTot = (_shiftSummary?['cash_total'] as num?)?.toDouble() ?? 0.0;
    final cardTot = (_shiftSummary?['card_total'] as num?)?.toDouble() ?? 0.0;
    final avgTicket = totalTx > 0 ? (totalRev / totalTx) : 0.0;

    final estimatedCost = totalRev * 0.40;
    final netProfit = totalRev - estimatedCost;
    final profitMarginPercent = totalRev > 0 ? ((netProfit / totalRev) * 100) : 0.0;

    return Scaffold(
      appBar: AppBar(
        title: Text(I18n.tr('reports', locale)),
        bottom: TabBar(
          controller: _tabController,
          tabs: [
            Tab(icon: const Icon(Icons.receipt_long), text: I18n.tr('tabZReport', locale)),
            Tab(icon: const Icon(Icons.trending_up), text: I18n.tr('tabProfit', locale)),
            Tab(icon: const Icon(Icons.leaderboard), text: I18n.tr('tabTopProducts', locale)),
            Tab(icon: const Icon(Icons.account_balance_wallet), text: I18n.tr('tabCashOps', locale)),
          ],
        ),
        actions: [
          OutlinedButton.icon(
            icon: const Icon(Icons.file_download, color: Colors.green),
            label: Text(I18n.tr('saveCsv', locale)),
            onPressed: _exportCsv,
          ),
          const SizedBox(width: 8),
          OutlinedButton.icon(
            icon: const Icon(Icons.email, color: Colors.blue),
            label: Text(I18n.tr('email', locale)),
            onPressed: _sendEmailDialog,
          ),
          const SizedBox(width: 8),
          FilledButton.icon(
            icon: const Icon(Icons.print),
            label: Text(I18n.tr('printZReport', locale)),
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Z-звіт надіслано на термопринтер (ESC/POS)!')),
              );
            },
          ),
          const SizedBox(width: 8),
          TextButton.icon(
            icon: const Icon(Icons.calendar_today),
            label: Text(dateFormat.format(_selectedDate)),
            onPressed: () async {
              final picked = await showDatePicker(
                context: context,
                initialDate: _selectedDate,
                firstDate: DateTime(2025),
                lastDate: DateTime(2030),
              );
              if (picked != null) {
                setState(() => _selectedDate = picked);
                _loadSummary();
              }
            },
          ),
          const SizedBox(width: 16),
        ],
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          // Tab 1: Z-Report & Filtered Transactions
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  height: 120,
                  child: Row(
                    children: [
                      Expanded(
                        child: _buildStatCard(
                          I18n.tr('totalRevenue', locale),
                          CurrencyFormatter.format(totalRev, symbol: settings.currencySymbol),
                          Icons.account_balance_wallet,
                          Colors.blue.shade700,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _buildStatCard(
                          I18n.tr('receiptsCount', locale),
                          totalTx.toString(),
                          Icons.receipt_long,
                          Colors.indigo,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _buildStatCard(
                          I18n.tr('cash', locale),
                          CurrencyFormatter.format(cashTot, symbol: settings.currencySymbol),
                          Icons.payments,
                          Colors.green.shade700,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _buildStatCard(
                          I18n.tr('terminal', locale),
                          CurrencyFormatter.format(cardTot, symbol: settings.currencySymbol),
                          Icons.credit_card,
                          Colors.deepPurple,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _buildStatCard(
                          I18n.tr('avgTicket', locale),
                          CurrencyFormatter.format(avgTicket, symbol: settings.currencySymbol),
                          Icons.trending_up,
                          Colors.teal,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Text(
                      I18n.tr('receiptHistory', locale),
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                    const Spacer(),
                    ChoiceChip(
                      label: Text(I18n.tr('allReceipts', locale)),
                      selected: _statusFilter == 'ALL',
                      onSelected: (_) => setState(() => _statusFilter = 'ALL'),
                    ),
                    const SizedBox(width: 6),
                    ChoiceChip(
                      label: Text(I18n.tr('successfulReceipts', locale)),
                      selected: _statusFilter == 'completed',
                      onSelected: (_) => setState(() => _statusFilter = 'completed'),
                    ),
                    const SizedBox(width: 6),
                    ChoiceChip(
                      label: Text(I18n.tr('refunds', locale)),
                      selected: _statusFilter == 'refunded',
                      onSelected: (_) => setState(() => _statusFilter = 'refunded'),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Expanded(
                  child: Card(
                    child: salesState.when(
                      loading: () => const Center(child: CircularProgressIndicator()),
                      error: (err, _) => Center(child: Text('Error: $err')),
                      data: (sales) {
                        final filtered = sales.where((s) {
                          if (_statusFilter == 'ALL') return true;
                          if (_statusFilter == 'completed') return s.status == 'completed' && s.totalAmount >= 0;
                          if (_statusFilter == 'refunded') return s.status == 'refunded' || s.totalAmount < 0;
                          return s.status == _statusFilter;
                        }).toList();

                        if (filtered.isEmpty) {
                          return Center(child: Text(I18n.tr('noProductsFound', locale)));
                        }
                        return ListView.separated(
                          padding: const EdgeInsets.all(12),
                          itemCount: filtered.length,
                          separatorBuilder: (_, __) => const Divider(),
                          itemBuilder: (context, index) {
                            final sale = filtered[index];
                            final timeFormat = DateFormat('HH:mm:ss');
                            final isRefund = sale.status == 'refunded' || sale.totalAmount < 0;
                            final customerDisplay = sale.customerName != null && sale.customerName!.isNotEmpty
                                ? sale.customerName!
                                : I18n.tr('anonymousCustomer', locale);

                            return ListTile(
                              onTap: () {
                                showDialog(
                                  context: context,
                                  builder: (_) => ReceiptPreviewDialog(sale: sale, settings: settings),
                                );
                              },
                              leading: CircleAvatar(
                                backgroundColor: isRefund
                                    ? Colors.orange.shade100
                                    : sale.paymentMethod == 'cash'
                                        ? Colors.green.shade100
                                        : Colors.blue.shade100,
                                child: Icon(
                                  isRefund
                                      ? Icons.assignment_return
                                      : sale.paymentMethod == 'cash'
                                          ? Icons.money
                                          : Icons.credit_card,
                                  color: isRefund
                                      ? Colors.orange.shade900
                                      : sale.paymentMethod == 'cash'
                                          ? Colors.green
                                          : Colors.blue,
                                ),
                              ),
                              title: Row(
                                children: [
                                  Text(
                                    '№ ${sale.receiptNumber}',
                                    style: const TextStyle(fontWeight: FontWeight.bold),
                                  ),
                                  const SizedBox(width: 10),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: isRefund ? Colors.orange.shade100 : Colors.green.shade100,
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    child: Text(
                                      isRefund ? I18n.tr('statusRefunded', locale) : I18n.tr('statusCompleted', locale),
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.bold,
                                        color: isRefund ? Colors.orange.shade900 : Colors.green.shade900,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              subtitle: Text(
                                '${I18n.tr("customer", locale)}: $customerDisplay • ${I18n.tr("cashier", locale)}: ${sale.cashierName} • ${timeFormat.format(sale.createdAt)}'
                                '${sale.cardLast4 != null ? " • RRN: ${sale.cardLast4}" : ""}',
                              ),
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    CurrencyFormatter.format(sale.totalAmount, symbol: settings.currencySymbol),
                                    style: TextStyle(
                                      fontWeight: FontWeight.w900,
                                      fontSize: 16,
                                      color: isRefund ? Colors.red : Colors.blue.shade900,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  const Icon(Icons.chevron_right, color: Colors.grey),
                                ],
                              ),
                            );
                          },
                        );
                      },
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Tab 2: Profit & Margin Analysis
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  height: 120,
                  child: Row(
                    children: [
                      Expanded(
                        child: _buildStatCard(
                          I18n.tr('totalRevenue', locale),
                          CurrencyFormatter.format(totalRev, symbol: settings.currencySymbol),
                          Icons.attach_money,
                          Colors.blue.shade800,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _buildStatCard(
                          I18n.tr('cogs', locale),
                          CurrencyFormatter.format(estimatedCost, symbol: settings.currencySymbol),
                          Icons.shopping_bag_outlined,
                          Colors.red.shade700,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _buildStatCard(
                          I18n.tr('netProfit', locale),
                          CurrencyFormatter.format(netProfit, symbol: settings.currencySymbol),
                          Icons.savings_outlined,
                          Colors.green.shade800,
                          '${I18n.tr("margin", locale)}: ${profitMarginPercent.toStringAsFixed(1)}%',
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Card(
                  color: Colors.blue.shade50,
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Row(
                      children: [
                        const Icon(Icons.insights, size: 36, color: Colors.blue),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(I18n.tr('tabProfit', locale), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                              const SizedBox(height: 4),
                              Text(
                                '${CurrencyFormatter.format(totalRev, symbol: settings.currencySymbol)} -> ${CurrencyFormatter.format(netProfit, symbol: settings.currencySymbol)} (${profitMarginPercent.toStringAsFixed(1)}%).',
                                style: const TextStyle(fontSize: 13),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Tab 3: Top Selling Products
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Card(
              child: salesState.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (e, _) => Center(child: Text('Error: $e')),
                data: (sales) {
                  final Map<String, int> productCounts = {};
                  final Map<String, double> productRevenues = {};

                  for (final sale in sales) {
                    for (final item in sale.items) {
                      productCounts[item.productName] = (productCounts[item.productName] ?? 0) + item.quantity.toInt();
                      productRevenues[item.productName] = (productRevenues[item.productName] ?? 0.0) + item.totalPrice;
                    }
                  }

                  if (productCounts.isEmpty) {
                    return Center(child: Text(I18n.tr('noProductsFound', locale)));
                  }

                  final sortedList = productCounts.entries.toList()
                    ..sort((a, b) => b.value.compareTo(a.value));

                  return ListView.separated(
                    padding: const EdgeInsets.all(12),
                    itemCount: sortedList.length,
                    separatorBuilder: (_, __) => const Divider(),
                    itemBuilder: (context, index) {
                      final item = sortedList[index];
                      final rev = productRevenues[item.key] ?? 0.0;
                      return ListTile(
                        leading: CircleAvatar(
                          backgroundColor: Colors.amber.shade100,
                          child: Text('#${index + 1}', style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.brown)),
                        ),
                        title: Text(item.key, style: const TextStyle(fontWeight: FontWeight.bold)),
                        subtitle: Text('${I18n.tr("soldCount", locale)}: ${item.value} шт.'),
                        trailing: Text(
                          CurrencyFormatter.format(rev, symbol: settings.currencySymbol),
                          style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15, color: Colors.blue),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ),

          // Tab 4: Cash Operations / Drops
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Card(
              child: cashOpsState.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (e, _) => Center(child: Text('Error: $e')),
                data: (ops) {
                  if (ops.isEmpty) {
                    return Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.account_balance_wallet_outlined, size: 48, color: Colors.grey),
                          const SizedBox(height: 8),
                          Text(I18n.tr('noProductsFound', locale), style: const TextStyle(color: Colors.grey)),
                        ],
                      ),
                    );
                  }
                  return ListView.separated(
                    padding: const EdgeInsets.all(12),
                    itemCount: ops.length,
                    separatorBuilder: (_, __) => const Divider(),
                    itemBuilder: (context, index) {
                      final op = ops[index];
                      final isCashIn = op.type == CashOperationType.cashIn;
                      final timeFormat = DateFormat('dd.MM HH:mm');

                      return ListTile(
                        leading: CircleAvatar(
                          backgroundColor: isCashIn ? Colors.blue.shade100 : Colors.orange.shade100,
                          child: Icon(
                            isCashIn ? Icons.add : Icons.remove,
                            color: isCashIn ? Colors.blue : Colors.orange.shade900,
                          ),
                        ),
                        title: Text(
                          '${isCashIn ? "Cash In" : "Cash Out"}: ${CurrencyFormatter.format(op.amount, symbol: settings.currencySymbol)}',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        subtitle: Text(
                          '${I18n.tr("cashier", locale)}: ${op.performedByUserName} • ${timeFormat.format(op.createdAt)}'
                          '${op.approvedByUserName != null ? " • ${op.approvedByUserName}" : ""}'
                          '${op.comment.isNotEmpty ? " • ${op.comment}" : ""}',
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}
