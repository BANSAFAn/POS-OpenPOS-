import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../domain/entities/sale_transaction.dart';
import '../../domain/entities/app_settings.dart';
import '../../core/utils/receipt_generator.dart';
import '../../core/utils/i18n.dart';

class ReceiptPreviewDialog extends StatelessWidget {
  final SaleTransaction sale;
  final AppSettings settings;

  const ReceiptPreviewDialog({
    super.key,
    required this.sale,
    required this.settings,
  });

  @override
  Widget build(BuildContext context) {
    final receiptText = ReceiptGenerator.generateTextReceipt(sale, settings);
    final locale = settings.locale;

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
                Row(
                  children: [
                    const Icon(Icons.receipt_long, color: Colors.blue),
                    const SizedBox(width: 8),
                    Text(
                      I18n.tr('electronicReceipt', locale),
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
            Container(
              height: 340,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                border: Border.all(color: Colors.grey.shade300),
                borderRadius: BorderRadius.circular(8),
              ),
              child: SingleChildScrollView(
                child: SelectableText(
                  receiptText,
                  style: const TextStyle(
                    fontFamily: 'monospace',
                    fontSize: 13,
                    height: 1.35,
                    color: Colors.black87,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    icon: const Icon(Icons.copy, size: 16),
                    label: Text(I18n.tr('copyReceipt', locale)),
                    onPressed: () async {
                      await Clipboard.setData(ClipboardData(text: receiptText));
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            backgroundColor: Colors.indigo,
                            content: Text(I18n.tr('receiptCopied', locale)),
                          ),
                        );
                      }
                    },
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(backgroundColor: Colors.green.shade700),
                    onPressed: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text(I18n.tr('sentToPrint', locale))),
                      );
                      Navigator.of(context).pop();
                    },
                    icon: const Icon(Icons.print),
                    label: Text(I18n.tr('print', locale)),
                  ),
                ),
              ],
            )
          ],
        ),
      ),
    );
  }
}
