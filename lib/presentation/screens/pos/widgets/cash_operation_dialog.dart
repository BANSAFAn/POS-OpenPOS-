import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../domain/entities/cash_operation.dart';
import '../../../providers/auth_provider.dart';
import '../../../providers/cash_operations_provider.dart';
import '../../../providers/settings_provider.dart';
import '../../../widgets/manager_override_dialog.dart';

class CashOperationDialog extends ConsumerStatefulWidget {
  const CashOperationDialog({super.key});

  @override
  ConsumerState<CashOperationDialog> createState() => _CashOperationDialogState();
}

class _CashOperationDialogState extends ConsumerState<CashOperationDialog> {
  CashOperationType _selectedType = CashOperationType.cashOut;
  final TextEditingController _amountController = TextEditingController();
  final TextEditingController _commentController = TextEditingController();
  bool _isProcessing = false;

  @override
  void dispose() {
    _amountController.dispose();
    _commentController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final amount = double.tryParse(_amountController.text) ?? 0.0;
    if (amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Введіть коректну суму!')),
      );
      return;
    }

    final currentUser = ref.read(authProvider).currentUser;
    String? approvedByUserId;
    String? approvedByUserName;

    // If cashier is doing cashOut or safeDrop (витяг / інкасація), require Senior / Manager override PIN!
    if (_selectedType != CashOperationType.cashIn && (currentUser == null || !currentUser.isManager)) {
      final actionName = _selectedType == CashOperationType.safeDrop ? 'Інкасація сейфу' : 'Службовий витяг готівки';
      final approvedUser = await ManagerOverrideDialog.requestApproval(context, actionName);
      if (approvedUser == null) {
        // Cancelled or invalid PIN
        return;
      }
      approvedByUserId = approvedUser.id;
      approvedByUserName = approvedUser.name;
    }

    setState(() => _isProcessing = true);

    await ref.read(cashOperationsProvider.notifier).recordOperation(
          type: _selectedType,
          amount: amount,
          comment: _commentController.text.trim(),
          approvedByUserId: approvedByUserId,
          approvedByUserName: approvedByUserName,
        );

    if (mounted) {
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: Colors.green.shade700,
          content: Text(
            'Операцію "${_selectedType == CashOperationType.cashIn ? "Внесення" : "Витяг"}" на суму $amount проведено успішно!',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsProvider);

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Container(
        width: 440,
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
                    Icon(Icons.account_balance_wallet_outlined, color: Colors.blue),
                    SizedBox(width: 8),
                    Text(
                      'Касові операції (Готівка)',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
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
            const SizedBox(height: 8),
            // Operation Type Toggle
            Row(
              children: [
                Expanded(
                  child: ChoiceChip(
                    avatar: const Icon(Icons.add_circle_outline, size: 16),
                    label: const Text('Службове внесення'),
                    selected: _selectedType == CashOperationType.cashIn,
                    onSelected: (_) => setState(() => _selectedType = CashOperationType.cashIn),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: ChoiceChip(
                    avatar: const Icon(Icons.remove_circle_outline, size: 16),
                    label: const Text('Службовий витяг'),
                    selected: _selectedType == CashOperationType.cashOut,
                    onSelected: (_) => setState(() => _selectedType = CashOperationType.cashOut),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _amountController,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: 'Сума готівки (${settings.currencySymbol})',
                prefixIcon: const Icon(Icons.payments_outlined),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _commentController,
              decoration: const InputDecoration(
                labelText: 'Коментар / Підстава (наприклад, Розмінна монета, Інкасація)',
                prefixIcon: Icon(Icons.comment_outlined),
              ),
            ),
            const SizedBox(height: 14),
            if (_selectedType != CashOperationType.cashIn)
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.amber.shade50,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.amber.shade300),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.lock_outline, color: Colors.orange, size: 20),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Службове вилучення потребує підтвердження PIN старшого касира або адміністратора.',
                        style: TextStyle(fontSize: 11, color: Colors.black87),
                      ),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 18),
            ElevatedButton(
              onPressed: _isProcessing ? null : _submit,
              style: ElevatedButton.styleFrom(
                backgroundColor: _selectedType == CashOperationType.cashIn ? Colors.blue : Colors.orange.shade800,
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
              child: _isProcessing
                  ? const CircularProgressIndicator(color: Colors.white)
                  : Text(
                      _selectedType == CashOperationType.cashIn ? 'Провести внесення' : 'Провести витяг готівки',
                      style: const TextStyle(fontSize: 16, color: Colors.white, fontWeight: FontWeight.bold),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
