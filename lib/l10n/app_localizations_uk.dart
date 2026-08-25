// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Ukrainian (`uk`).
class AppLocalizationsUk extends AppLocalizations {
  AppLocalizationsUk([String locale = 'uk']) : super(locale);

  @override
  String get appTitle => 'OpenPOS';

  @override
  String get welcomeMessage => 'Ласкаво просимо до OpenPOS';

  @override
  String get login => 'Вхід';

  @override
  String get enterPin => 'Введіть PIN-код касира';

  @override
  String get cashier => 'Касир';

  @override
  String get manager => 'Менеджер';

  @override
  String get admin => 'Адміністратор';

  @override
  String get pos => 'Каса';

  @override
  String get inventory => 'Склад';

  @override
  String get reports => 'Звіти';

  @override
  String get settings => 'Налаштування';

  @override
  String get logout => 'Вийти';

  @override
  String get searchProduct => 'Пошук товару або сканування штрихкоду...';

  @override
  String get allCategories => 'Всі категорії';

  @override
  String get cart => 'Кошик';

  @override
  String get cartEmpty => 'Кошик порожній';

  @override
  String get items => 'товарів';

  @override
  String get subtotal => 'Проміжний підсумок';

  @override
  String get tax => 'ПДВ';

  @override
  String get discount => 'Знижка';

  @override
  String get total => 'Разом до сплати';

  @override
  String get clearCart => 'Очистити кошик';

  @override
  String get checkout => 'Оплата';

  @override
  String get payment => 'Розрахунок';

  @override
  String get cash => 'Готівка';

  @override
  String get card => 'Банківська картка';

  @override
  String get qrPayment => 'QR-код / Гаманець';

  @override
  String get exactAmount => 'Без решти';

  @override
  String get tenderedAmount => 'Отримано від клієнта';

  @override
  String get change => 'Решта';

  @override
  String get completeSale => 'Провести чек';

  @override
  String get saleSuccess => 'Транзакцію успішно завершено!';

  @override
  String get receipt => 'Чек';

  @override
  String get printReceipt => 'Друкувати чек';

  @override
  String get newSale => 'Новий чек';

  @override
  String get productName => 'Назва товару';

  @override
  String get barcode => 'Штрихкод';

  @override
  String get price => 'Ціна';

  @override
  String get stock => 'Залишок';

  @override
  String get category => 'Категорія';

  @override
  String get actions => 'Дії';

  @override
  String get addProduct => 'Додати товар';

  @override
  String get editProduct => 'Редагувати товар';

  @override
  String get save => 'Зберегти';

  @override
  String get cancel => 'Скасувати';

  @override
  String get delete => 'Видалити';

  @override
  String get language => 'Мова інтерфейсу';

  @override
  String get currency => 'Валюта';

  @override
  String get taxRate => 'Ставка ПДВ (%)';

  @override
  String get printer => 'Термопринтер';

  @override
  String get printerIp => 'IP / Адреса принтера';

  @override
  String get receiptFooter => 'Текст у кінці чека';

  @override
  String get securityNotice =>
      'Стандарт PCI DSS: Номери карток та CVV не зберігаються локально.';

  @override
  String get dailyReport => 'Звіт за зміну (Z-звіт)';

  @override
  String get totalSales => 'Загальний виторг';

  @override
  String get totalTransactions => 'Кількість чеків';

  @override
  String get cashSales => 'Готівкою';

  @override
  String get cardSales => 'Карткою';

  @override
  String get avgTicket => 'Середній чек';
}
