import '../../domain/entities/sale_transaction.dart';
import '../../domain/entities/app_settings.dart';
import '../utils/receipt_generator.dart';

class EscPosService {
  static List<int> generatePrintBytes(SaleTransaction sale, AppSettings settings) {
    final text = ReceiptGenerator.generateTextReceipt(sale, settings);
    final List<int> bytes = [];

    bytes.addAll([0x1B, 0x40]);
    bytes.addAll([0x1B, 0x61, 0x01]);
    bytes.addAll(text.codeUnits);
    bytes.addAll([0x1B, 0x64, 0x03]);
    bytes.addAll([0x1D, 0x56, 0x00]);

    return bytes;
  }
}
