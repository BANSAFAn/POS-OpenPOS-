import 'dart:io';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import '../../domain/entities/sale_transaction.dart';
import '../../domain/entities/app_settings.dart';
import '../utils/currency_formatter.dart';

class ReportExportService {
  static Future<File> exportDailyReportToCsv({
    required DateTime date,
    required Map<String, dynamic> summary,
    required List<SaleTransaction> transactions,
    required AppSettings settings,
  }) async {
    final dateFormat = DateFormat('dd.MM.yyyy');
    final timeFormat = DateFormat('HH:mm:ss');
    final fileNameDateFormat = DateFormat('yyyy-MM-dd');

    final totalRev = (summary['total_revenue'] as num?)?.toDouble() ?? 0.0;
    final totalTx = summary['total_transactions'] ?? 0;
    final cashTot = (summary['cash_total'] as num?)?.toDouble() ?? 0.0;
    final cardTot = (summary['card_total'] as num?)?.toDouble() ?? 0.0;
    final qrTot = (summary['qr_total'] as num?)?.toDouble() ?? 0.0;
    final discTot = (summary['discount_total'] as num?)?.toDouble() ?? 0.0;
    final taxTot = (summary['tax_total'] as num?)?.toDouble() ?? 0.0;

    final buffer = StringBuffer();

    // Generate Beautiful HTML-Excel Spreadsheet with CSS styling, colors, borders, and padding
    buffer.writeln('<html xmlns:o="urn:schemas-microsoft-com:office:office" xmlns:x="urn:schemas-microsoft-com:office:excel" xmlns="http://www.w3.org/TR/REC-html40">');
    buffer.writeln('<head>');
    buffer.writeln('<meta http-equiv="Content-Type" content="text/html; charset=utf-8">');
    buffer.writeln('<style>');
    buffer.writeln('''
      body { font-family: "Segoe UI", Arial, sans-serif; background-color: #f8fafc; color: #1e293b; margin: 20px; }
      .header-card { background: #1e40af; color: #ffffff; padding: 20px; border-radius: 8px; margin-bottom: 20px; }
      .header-title { font-size: 20px; font-weight: bold; margin-bottom: 6px; }
      .header-meta { font-size: 13px; color: #e2e8f0; }
      
      table.styled-table { width: 100%; border-collapse: collapse; margin-bottom: 24px; background: #ffffff; border: 1px solid #cbd5e1; font-size: 13px; }
      table.styled-table th { background: #334155; color: #ffffff; font-weight: 600; text-align: left; padding: 12px 14px; border: 1px solid #475569; }
      table.styled-table td { padding: 10px 14px; border: 1px solid #e2e8f0; vertical-align: middle; }
      table.styled-table tr:nth-child(even) { background-color: #f8fafc; }
      
      .kpi-table th { background: #1e3a8a; }
      .kpi-val { font-size: 15px; font-weight: bold; color: #0f172a; text-align: right; }
      .total-row { background: #dcfce7 !important; font-weight: bold; font-size: 14px; color: #166534; }
      
      .badge-success { background: #dcfce7; color: #15803d; padding: 4px 8px; border-radius: 4px; font-weight: bold; font-size: 11px; }
      .badge-refund { background: #ffedd5; color: #c2410c; padding: 4px 8px; border-radius: 4px; font-weight: bold; font-size: 11px; }
      .text-right { text-align: right; }
      .section-heading { font-size: 16px; font-weight: bold; color: #1e293b; margin: 18px 0 8px 0; }
    ''');
    buffer.writeln('</style>');
    buffer.writeln('</head>');
    buffer.writeln('<body>');

    // Header Block
    buffer.writeln('<div class="header-card">');
    buffer.writeln('  <div class="header-title">📊 ОФІЦІЙНИЙ Z-ЗВІТ ЗА ЗМІНУ: ${settings.storeName}</div>');
    buffer.writeln('  <div class="header-meta">Дата зміни: <b>${dateFormat.format(date)}</b> | Адреса: <b>${settings.storeAddress}</b> | ІПН: <b>${settings.taxId}</b> | Валюта: <b>${settings.currencySymbol} (${settings.currencyCode})</b></div>');
    buffer.writeln('  <div class="header-meta">Сформовано в системі OpenPOS: <b>${DateFormat('dd.MM.yyyy HH:mm:ss').format(DateTime.now())}</b></div>');
    buffer.writeln('</div>');

    // Section 1: KPI Summary
    buffer.writeln('<div class="section-heading">📌 ФІНАНСОВІ ПІДСУМКИ ТА БАЛАНС ЗМІНИ</div>');
    buffer.writeln('<table class="styled-table kpi-table">');
    buffer.writeln('<thead><tr><th style="width:40%;">Показник</th><th style="width:25%; text-align:right;">Сума (${settings.currencySymbol})</th><th style="width:35%;">Деталізація / Коментар</th></tr></thead>');
    buffer.writeln('<tbody>');
    buffer.writeln('<tr class="total-row"><td><b>💰 Загальний виторг (Виручка)</b></td><td class="text-right"><b>${CurrencyFormatter.format(totalRev, symbol: settings.currencySymbol)}</b></td><td>Всього реалізовано за зміну</td></tr>');
    buffer.writeln('<tr><td>Кількість успішних чеків</td><td class="text-right"><b>$totalTx</b></td><td>Проведених фіскальних чеків</td></tr>');
    buffer.writeln('<tr><td>💵 Готівкова каса</td><td class="text-right">${CurrencyFormatter.format(cashTot, symbol: settings.currencySymbol)}</td><td>Оплата готівкою</td></tr>');
    buffer.writeln('<tr><td>💳 Безготівковий еквайринг</td><td class="text-right">${CurrencyFormatter.format(cardTot, symbol: settings.currencySymbol)}</td><td>Банківські POS-термінали (NFC / Картка)</td></tr>');
    buffer.writeln('<tr><td>📱 Оплата через QR-код</td><td class="text-right">${CurrencyFormatter.format(qrTot, symbol: settings.currencySymbol)}</td><td>Електронні платежі</td></tr>');
    buffer.writeln('<tr><td>🎁 Сума наданих знижок</td><td class="text-right">${CurrencyFormatter.format(discTot, symbol: settings.currencySymbol)}</td><td>Бонуси лояльності та промо-акції</td></tr>');
    buffer.writeln('<tr><td>🏛️ Сума ПДВ (${settings.taxRate.toStringAsFixed(0)}%)</td><td class="text-right">${CurrencyFormatter.format(taxTot, symbol: settings.currencySymbol)}</td><td>Податкові зобов\'язання</td></tr>');
    buffer.writeln('</tbody>');
    buffer.writeln('</table>');

    // Section 2: Detailed Registry of Sales
    buffer.writeln('<div class="section-heading">🧾 ДЕТАЛЬНИЙ РЕЄСТР ЧЕКІВ ТА ПЛАТЕЖІВ</div>');
    buffer.writeln('<table class="styled-table">');
    buffer.writeln('<thead><tr><th>№ Чека</th><th>Час</th><th>Касир</th><th>Покупець</th><th>Спосіб оплати</th><th style="text-align:right;">Сума (${settings.currencySymbol})</th><th>RRN Терміналу</th><th>Статус чека</th></tr></thead>');
    buffer.writeln('<tbody>');

    for (final sale in transactions) {
      final isRefund = sale.status == 'refunded' || sale.totalAmount < 0;
      final customerName = sale.customerName != null && sale.customerName!.isNotEmpty
          ? sale.customerName!
          : 'Анонімний';
      final formattedAmount = CurrencyFormatter.format(sale.totalAmount, symbol: settings.currencySymbol);

      buffer.writeln('<tr>');
      buffer.writeln('  <td><b>${sale.receiptNumber}</b></td>');
      buffer.writeln('  <td>${timeFormat.format(sale.createdAt)}</td>');
      buffer.writeln('  <td>${sale.cashierName}</td>');
      buffer.writeln('  <td>$customerName</td>');
      buffer.writeln('  <td>${sale.paymentMethod.toUpperCase()}</td>');
      buffer.writeln('  <td class="text-right"><b>$formattedAmount</b></td>');
      buffer.writeln('  <td>${sale.cardLast4 ?? "-"}</td>');
      buffer.writeln('  <td><span class="${isRefund ? 'badge-refund' : 'badge-success'}">${isRefund ? 'ПОВЕРНЕННЯ' : 'УСПІШНО'}</span></td>');
      buffer.writeln('</tr>');
    }

    buffer.writeln('</tbody>');
    buffer.writeln('</table>');
    buffer.writeln('</body>');
    buffer.writeln('</html>');

    final directory = await getApplicationDocumentsDirectory();
    final reportsDir = Directory('${directory.path}/OpenPOS/Reports');
    if (!await reportsDir.exists()) {
      await reportsDir.create(recursive: true);
    }

    final file = File('${reportsDir.path}/Z_Report_${fileNameDateFormat.format(date)}.xls');
    await file.writeAsString(buffer.toString());
    return file;
  }
}
