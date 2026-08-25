import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/security/pci_dss_helper.dart';
import '../../data/datasources/app_database.dart';
import '../../domain/entities/user.dart';
import 'touch_keypad.dart';

class ManagerOverrideDialog extends ConsumerStatefulWidget {
  final String actionTitle;

  const ManagerOverrideDialog({
    super.key,
    required this.actionTitle,
  });

  static Future<User?> requestApproval(BuildContext context, String actionTitle) async {
    return await showDialog<User>(
      context: context,
      barrierDismissible: false,
      builder: (_) => ManagerOverrideDialog(actionTitle: actionTitle),
    );
  }

  @override
  ConsumerState<ManagerOverrideDialog> createState() => _ManagerOverrideDialogState();
}

class _ManagerOverrideDialogState extends ConsumerState<ManagerOverrideDialog> {
  String _pin = '';
  String? _error;
  bool _isLoading = false;

  void _handleKeyPress(String key) {
    if (_pin.length < 4) {
      setState(() {
        _pin += key;
        _error = null;
      });
      if (_pin.length == 4) {
        _verifyPin();
      }
    }
  }

  void _handleDelete() {
    if (_pin.isNotEmpty) {
      setState(() {
        _pin = _pin.substring(0, _pin.length - 1);
      });
    }
  }

  void _handleClear() {
    setState(() {
      _pin = '';
      _error = null;
    });
  }

  Future<void> _verifyPin() async {
    setState(() => _isLoading = true);
    final db = await AppDatabase.instance.database;
    final pinHash = PciDssHelper.hashPin(_pin);

    final maps = await db.query(
      'users',
      where: 'pin_hash = ? AND (role = ? OR role = ?) AND is_active = 1',
      whereArgs: [pinHash, 'manager', 'admin'],
      limit: 1,
    );

    setState(() => _isLoading = false);

    if (maps.isNotEmpty && mounted) {
      final approvingUser = User.fromMap(maps.first);
      Navigator.of(context).pop(approvingUser);
    } else {
      setState(() {
        _error = 'Невірний PIN. Потрібен PIN старшого касира (2222) або адміна (1111).';
        _pin = '';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Container(
        width: 360,
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Row(
                  children: [
                    Icon(Icons.shield_outlined, color: Colors.orange, size: 24),
                    SizedBox(width: 8),
                    Text(
                      'Підтвердження дії',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.of(context).pop(null),
                ),
              ],
            ),
            const Divider(),
            const SizedBox(height: 8),
            Text(
              'Дія: ${widget.actionTitle}',
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Colors.blueGrey),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 4),
            const Text(
              'Введіть PIN старшого касира (2222) або адміністратора (1111):',
              style: TextStyle(fontSize: 12, color: Colors.grey),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            // Dots display
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(4, (index) {
                final isFilled = index < _pin.length;
                return Container(
                  margin: const EdgeInsets.symmetric(horizontal: 6),
                  width: 16,
                  height: 16,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: isFilled ? Colors.orange.shade700 : Colors.grey.shade300,
                  ),
                );
              }),
            ),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Text(
                  _error!,
                  style: const TextStyle(color: Colors.red, fontSize: 12),
                  textAlign: TextAlign.center,
                ),
              ),
            const SizedBox(height: 12),
            if (_isLoading)
              const CircularProgressIndicator()
            else
              TouchKeypad(
                onKeyPress: _handleKeyPress,
                onDelete: _handleDelete,
                onClear: _handleClear,
              ),
          ],
        ),
      ),
    );
  }
}
