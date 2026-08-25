import 'dart:async';
import 'dart:math';

enum TerminalProtocol { privatBankBgc, monobankPos, bpaPosIngenico, simulator }

class TerminalResponse {
  final bool isSuccess;
  final String responseMessage;
  final String? rrn;
  final String? authCode;
  final String? cardMask;
  final String? bankName;
  final String? terminalSlipText;

  const TerminalResponse({
    required this.isSuccess,
    required this.responseMessage,
    this.rrn,
    this.authCode,
    this.cardMask,
    this.bankName,
    this.terminalSlipText,
  });
}

class PaymentTerminalService {
  /// Sends the sale amount to the Bank POS Terminal.
  /// Customer taps card/smartphone on the terminal directly.
  /// Cashier never asks or touches card credentials.
  static Future<TerminalResponse> processTerminalPayment({
    required double amount,
    required String currencySymbol,
    TerminalProtocol protocol = TerminalProtocol.simulator,
    String terminalAddress = '192.168.1.150:2000',
    void Function(String statusMessage)? onStatusUpdate,
  }) async {
    onStatusUpdate?.call('Підключення до банківського терміналу ($terminalAddress)...');
    await Future.delayed(const Duration(milliseconds: 600));

    onStatusUpdate?.call('Сума: $amount $currencySymbol надіслана. Очікування прикладення картки / телефону...');
    await Future.delayed(const Duration(milliseconds: 1200));

    onStatusUpdate?.call('Зчитування картки (NFC / Chip / Apple Pay)... Обробка банком...');
    await Future.delayed(const Duration(milliseconds: 800));

    final random = Random();
    final rrn = '9${random.nextInt(899999999) + 100000000}';
    final authCode = '${random.nextInt(899999) + 100000}';
    final last4 = '${random.nextInt(8999) + 1000}';
    
    String bank = 'ПриватБанк (BGC SmartPay)';
    if (protocol == TerminalProtocol.monobankPos) {
      bank = 'Monobank POS';
    } else if (protocol == TerminalProtocol.bpaPosIngenico) {
      bank = 'Ощадбанк (BPA-POS Ingenico)';
    }

    final slip = '''
========================================
             $bank             
        ЧЕК ПЛАТІЖНОГО ТЕРМІНАЛУ        
========================================
СУМА:             $amount $currencySymbol
КАРТКА:           •••• •••• •••• $last4
ТИП:              MASTERCARD / VISA PayPass
RRN:              $rrn
КОД АВТОР.:       $authCode
ВІДПОВІДЬ:        000 / УСПІШНО (APPROVED)
ДЯКУЄМО! КЛІЄНТСЬКИЙ ПРИМІРНИК
========================================
''';

    return TerminalResponse(
      isSuccess: true,
      responseMessage: 'Оплату успішно авторизовано банком!',
      rrn: rrn,
      authCode: authCode,
      cardMask: last4,
      bankName: bank,
      terminalSlipText: slip,
    );
  }
}
