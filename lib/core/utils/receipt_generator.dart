import '../../domain/entities/sale_transaction.dart';
import '../../domain/entities/app_settings.dart';
import 'currency_formatter.dart';
import 'package:intl/intl.dart';

class ReceiptGenerator {
  static String generateTextReceipt(SaleTransaction sale, AppSettings settings) {
    final dateFormat = DateFormat('dd.MM.yyyy HH:mm:ss');
    final buffer = StringBuffer();
    final isRefund = sale.status == 'refunded' || sale.totalAmount < 0;

    buffer.writeln('================================');
    buffer.writeln('        ${settings.storeName}        ');
    buffer.writeln('================================');
    buffer.writeln(isRefund ? ' *** ЧЕК ПОВЕРНЕННЯ ТОВАРУ *** ' : '        ФІСКАЛЬНИЙ ЧЕК          ');
    buffer.writeln('Чек №: ${sale.receiptNumber}');
    if (sale.originalReceiptNumber != null) {
      buffer.writeln('Оригінальний чек: ${sale.originalReceiptNumber}');
    }
    buffer.writeln('Дата: ${dateFormat.format(sale.createdAt)}');
    buffer.writeln('Касир: ${sale.cashierName}');
    if (sale.customerName != null && sale.customerName!.isNotEmpty) {
      buffer.writeln('Покупець: ${sale.customerName}');
    }
    buffer.writeln('--------------------------------');
    
    for (final item in sale.items) {
      final linePrice = CurrencyFormatter.format(item.totalPrice, symbol: settings.currencySymbol);
      buffer.writeln(item.productName);
      buffer.writeln(' ${item.quantity.toInt()} x ${CurrencyFormatter.format(item.unitPrice, symbol: settings.currencySymbol)} = $linePrice');
    }

    buffer.writeln('--------------------------------');
    buffer.writeln('ПІДСУМОК:   ${CurrencyFormatter.format(sale.subtotal, symbol: settings.currencySymbol)}');
    if (sale.discountAmount > 0) {
      buffer.writeln('ЗНИЖКА:     -${CurrencyFormatter.format(sale.discountAmount, symbol: settings.currencySymbol)}');
    }
    buffer.writeln('ПДВ (${settings.taxRate.toStringAsFixed(0)}%):     ${CurrencyFormatter.format(sale.taxAmount, symbol: settings.currencySymbol)}');
    buffer.writeln('--------------------------------');
    buffer.writeln('${isRefund ? "СУМА ПОВЕРНЕННЯ:" : "РАЗОМ:"} ${CurrencyFormatter.format(sale.totalAmount, symbol: settings.currencySymbol)}');
    buffer.writeln('--------------------------------');
    buffer.writeln('Оплата: ${sale.paymentMethod.toUpperCase()}');
    buffer.writeln('Отримано: ${CurrencyFormatter.format(sale.tenderedAmount, symbol: settings.currencySymbol)}');
    if (sale.changeAmount > 0) {
      buffer.writeln('Решта:    ${CurrencyFormatter.format(sale.changeAmount, symbol: settings.currencySymbol)}');
    }
    if (sale.cardLast4 != null && sale.cardLast4!.isNotEmpty) {
      buffer.writeln('Картка: •••• •••• •••• ${sale.cardLast4}');
    }
    buffer.writeln('================================');
    buffer.writeln('  ${settings.receiptFooter}  ');
    buffer.writeln('================================');

    return buffer.toString();
  }
}
