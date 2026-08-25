import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/i18n.dart';
import '../../../../domain/entities/shift.dart';
import '../../../providers/shift_provider.dart';
import '../../../providers/settings_provider.dart';
import '../../../providers/auth_provider.dart';
import '../../../providers/sales_provider.dart';
import '../../../widgets/manager_override_dialog.dart';

class OpenShiftDialog extends ConsumerStatefulWidget {
  const OpenShiftDialog({super.key});

  @override
  ConsumerState<OpenShiftDialog> createState() => _OpenShiftDialogState();
}

class _OpenShiftDialogState extends ConsumerState<OpenShiftDialog> {
  final TextEditingController _floatController = TextEditingController(text: '500.00');
  bool _isProcessing = false;

  @override
  void dispose() {
    _floatController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final floatAmt = double.tryParse(_floatController.text) ?? 0.0;
    setState(() => _isProcessing = true);

    try {
      await ref.read(shiftProvider.notifier).openShift(initialFloatAmount: floatAmt);
      if (mounted) {
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            backgroundColor: Colors.green,
            content: Text('🟢 Зміну успішно відкрито!'),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Помилка: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsProvider);
    final user = ref.watch(authProvider).currentUser;
    final locale = settings.locale;

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Container(
        width: 440,
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Icon(Icons.wb_sunny_outlined, color: Colors.orange, size: 28),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    I18n.tr('openShiftTitle', locale),
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
            const Divider(),
            const SizedBox(height: 8),
            Text(
              '${I18n.tr("cashier", locale)}: ${user?.name ?? "Касир"} • ${DateFormat("dd.MM.yyyy HH:mm").format(DateTime.now())}',
              style: const TextStyle(color: Colors.blueGrey, fontSize: 13),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _floatController,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: '${I18n.tr("openingFloat", locale)} (${settings.currencySymbol})',
                prefixIcon: const Icon(Icons.payments_outlined),
                helperText: I18n.tr('openingFloatHelper', locale),
              ),
            ),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              icon: const Icon(Icons.lock_open),
              label: _isProcessing
                  ? const CircularProgressIndicator(color: Colors.white)
                  : Text(I18n.tr('openShiftBtn', locale), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.green.shade700,
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
              onPressed: _isProcessing ? null : _submit,
            ),
          ],
        ),
      ),
    );
  }
}

class CloseShiftDialog extends ConsumerStatefulWidget {
  final WorkShift currentShift;

  const CloseShiftDialog({super.key, required this.currentShift});

  @override
  ConsumerState<CloseShiftDialog> createState() => _CloseShiftDialogState();
}

class _CloseShiftDialogState extends ConsumerState<CloseShiftDialog> {
  late TextEditingController _cashController;
  bool _isProcessing = false;
  Map<String, dynamic>? _shiftSummary;

  @override
  void initState() {
    super.initState();
    _cashController = TextEditingController(text: widget.currentShift.openingCash.toStringAsFixed(2));
    _loadShiftSummary();
  }

  Future<void> _loadShiftSummary() async {
    final summary = await ref.read(salesProvider.notifier).getShiftSummary(
          openedAt: widget.currentShift.openedAt,
        );
    setState(() {
      _shiftSummary = summary;
      final cashSales = (summary['cash_total'] as num?)?.toDouble() ?? 0.0;
      final cashIn = (summary['cash_in_total'] as num?)?.toDouble() ?? 0.0;
      final cashOut = (summary['cash_out_total'] as num?)?.toDouble() ?? 0.0;
      final expected = widget.currentShift.openingCash + cashSales + cashIn - cashOut;
      _cashController.text = expected.toStringAsFixed(2);
    });
  }

  @override
  void dispose() {
    _cashController.dispose();
    super.dispose();
  }

  Future<void> _submitClose() async {
    final user = ref.read(authProvider).currentUser;
    if (user == null || !user.isManager) {
      final approved = await ManagerOverrideDialog.requestApproval(context, 'Закриття зміни # ${widget.currentShift.shiftNumber}');
      if (approved == null) return;
    }

    final actual = double.tryParse(_cashController.text) ?? widget.currentShift.openingCash;
    setState(() => _isProcessing = true);

    try {
      final closed = await ref.read(shiftProvider.notifier).closeShift(actualClosingCash: actual);
      if (mounted) {
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: Colors.red.shade800,
            content: Text('🔴 Зміну # ${closed.shiftNumber} закрито!'),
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
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsProvider);
    final locale = settings.locale;
    final cashSales = (_shiftSummary?['cash_total'] as num?)?.toDouble() ?? 0.0;
    final cashIn = (_shiftSummary?['cash_in_total'] as num?)?.toDouble() ?? 0.0;
    final cashOut = (_shiftSummary?['cash_out_total'] as num?)?.toDouble() ?? 0.0;
    final totalRev = (_shiftSummary?['total_revenue'] as num?)?.toDouble() ?? 0.0;
    final expectedInDrawer = widget.currentShift.openingCash + cashSales + cashIn - cashOut;
    final actualCounted = double.tryParse(_cashController.text) ?? expectedInDrawer;
    final diff = actualCounted - expectedInDrawer;

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Container(
        width: 480,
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
                    const Icon(Icons.nightlight_round, color: Colors.indigo, size: 28),
                    const SizedBox(width: 10),
                    Text('${I18n.tr("closeShiftTitle", locale)} #${widget.currentShift.shiftNumber}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  ],
                ),
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
            const Divider(),
            // Summary Info
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.blue.shade50,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(I18n.tr('openingCashLabel', locale)),
                      Text(CurrencyFormatter.format(widget.currentShift.openingCash, symbol: settings.currencySymbol), style: const TextStyle(fontWeight: FontWeight.bold)),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(I18n.tr('cashSalesLabel', locale)),
                      Text(
                        '+ ${CurrencyFormatter.format(cashSales, symbol: settings.currencySymbol)}',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: cashSales > 0 ? Colors.green.shade800 : Colors.black87,
                        ),
                      ),
                    ],
                  ),
                  if (cashIn > 0 || cashOut > 0) ...[
                    const SizedBox(height: 4),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(I18n.tr('cashOps', locale)),
                        Text(
                          '${cashIn > 0 ? "+${cashIn.toStringAsFixed(2)}" : ""}${cashOut > 0 ? " -${cashOut.toStringAsFixed(2)}" : ""} ${settings.currencySymbol}',
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 4),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(I18n.tr('totalRevLabel', locale)),
                      Text(CurrencyFormatter.format(totalRev, symbol: settings.currencySymbol), style: const TextStyle(fontWeight: FontWeight.bold)),
                    ],
                  ),
                  const Divider(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(I18n.tr('expectedCashLabel', locale), style: const TextStyle(fontWeight: FontWeight.bold)),
                      Text(CurrencyFormatter.format(expectedInDrawer, symbol: settings.currencySymbol), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.indigo)),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _cashController,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: '${I18n.tr("actualCashLabel", locale)} (${settings.currencySymbol})',
                prefixIcon: const Icon(Icons.payments),
                helperText: I18n.tr('actualCashHelper', locale),
              ),
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(I18n.tr('cashDifferenceLabel', locale), style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                Text(
                  diff.abs() < 0.01
                      ? '0.00 ${settings.currencySymbol} (${I18n.tr("exactMatch", locale)})'
                      : '${diff > 0 ? "+" : ""}${diff.toStringAsFixed(2)} ${settings.currencySymbol}',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                    color: diff.abs() < 0.01 ? Colors.green : (diff > 0 ? Colors.blue : Colors.red),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            ElevatedButton.icon(
              icon: const Icon(Icons.lock),
              label: _isProcessing
                  ? const CircularProgressIndicator(color: Colors.white)
                  : Text(I18n.tr('closeShiftBtn', locale), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red.shade800,
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
              onPressed: _isProcessing ? null : _submitClose,
            ),
          ],
        ),
      ),
    );
  }
}
