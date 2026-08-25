// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'OpenPOS';

  @override
  String get welcomeMessage => 'Welcome to OpenPOS';

  @override
  String get login => 'Sign In';

  @override
  String get enterPin => 'Enter your POS PIN';

  @override
  String get cashier => 'Cashier';

  @override
  String get manager => 'Manager';

  @override
  String get admin => 'Administrator';

  @override
  String get pos => 'Register';

  @override
  String get inventory => 'Inventory';

  @override
  String get reports => 'Reports';

  @override
  String get settings => 'Settings';

  @override
  String get logout => 'Logout';

  @override
  String get searchProduct => 'Search product or scan barcode...';

  @override
  String get allCategories => 'All Categories';

  @override
  String get cart => 'Cart';

  @override
  String get cartEmpty => 'Cart is empty';

  @override
  String get items => 'items';

  @override
  String get subtotal => 'Subtotal';

  @override
  String get tax => 'Tax (VAT)';

  @override
  String get discount => 'Discount';

  @override
  String get total => 'Total';

  @override
  String get clearCart => 'Clear Cart';

  @override
  String get checkout => 'Pay Now';

  @override
  String get payment => 'Payment';

  @override
  String get cash => 'Cash';

  @override
  String get card => 'Credit/Debit Card';

  @override
  String get qrPayment => 'QR / Digital Wallet';

  @override
  String get exactAmount => 'Exact Amount';

  @override
  String get tenderedAmount => 'Tendered Amount';

  @override
  String get change => 'Change';

  @override
  String get completeSale => 'Complete Transaction';

  @override
  String get saleSuccess => 'Sale completed successfully!';

  @override
  String get receipt => 'Receipt';

  @override
  String get printReceipt => 'Print Receipt';

  @override
  String get newSale => 'New Sale';

  @override
  String get productName => 'Product Name';

  @override
  String get barcode => 'Barcode';

  @override
  String get price => 'Price';

  @override
  String get stock => 'In Stock';

  @override
  String get category => 'Category';

  @override
  String get actions => 'Actions';

  @override
  String get addProduct => 'Add Product';

  @override
  String get editProduct => 'Edit Product';

  @override
  String get save => 'Save';

  @override
  String get cancel => 'Cancel';

  @override
  String get delete => 'Delete';

  @override
  String get language => 'Language';

  @override
  String get currency => 'Currency';

  @override
  String get taxRate => 'Tax Rate (%)';

  @override
  String get printer => 'Thermal Printer';

  @override
  String get printerIp => 'Printer IP / Address';

  @override
  String get receiptFooter => 'Receipt Footer Note';

  @override
  String get securityNotice =>
      'PCI DSS Compliance: No cardholder PAN/CVV stored locally.';

  @override
  String get dailyReport => 'Daily Shift Report (Z-Report)';

  @override
  String get totalSales => 'Total Revenue';

  @override
  String get totalTransactions => 'Transactions Count';

  @override
  String get cashSales => 'Cash Sales';

  @override
  String get cardSales => 'Card Sales';

  @override
  String get avgTicket => 'Average Check';
}
