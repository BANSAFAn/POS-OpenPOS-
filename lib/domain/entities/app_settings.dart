import 'package:equatable/equatable.dart';

class AppSettings extends Equatable {
  final String storeName;
  final String storeAddress;
  final String taxId;
  final String currencySymbol;
  final String currencyCode;
  final double taxRate; // Percentage (e.g. 20.0)
  final String locale; // 'uk', 'en', 'de'
  final String receiptFooter;
  final String printerAddress;
  final bool isDarkTheme;

  const AppSettings({
    this.storeName = 'OpenPOS Store',
    this.storeAddress = 'вул. Хрещатик, 1, Київ',
    this.taxId = '1234567890',
    this.currencySymbol = '₴',
    this.currencyCode = 'UAH',
    this.taxRate = 20.0,
    this.locale = 'uk',
    this.receiptFooter = 'Дякуємо за покупку! Завітайте ще!',
    this.printerAddress = '192.168.1.100',
    this.isDarkTheme = false,
  });

  AppSettings copyWith({
    String? storeName,
    String? storeAddress,
    String? taxId,
    String? currencySymbol,
    String? currencyCode,
    double? taxRate,
    String? locale,
    String? receiptFooter,
    String? printerAddress,
    bool? isDarkTheme,
  }) {
    return AppSettings(
      storeName: storeName ?? this.storeName,
      storeAddress: storeAddress ?? this.storeAddress,
      taxId: taxId ?? this.taxId,
      currencySymbol: currencySymbol ?? this.currencySymbol,
      currencyCode: currencyCode ?? this.currencyCode,
      taxRate: taxRate ?? this.taxRate,
      locale: locale ?? this.locale,
      receiptFooter: receiptFooter ?? this.receiptFooter,
      printerAddress: printerAddress ?? this.printerAddress,
      isDarkTheme: isDarkTheme ?? this.isDarkTheme,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'storeName': storeName,
      'storeAddress': storeAddress,
      'taxId': taxId,
      'currencySymbol': currencySymbol,
      'currencyCode': currencyCode,
      'taxRate': taxRate,
      'locale': locale,
      'receiptFooter': receiptFooter,
      'printerAddress': printerAddress,
      'isDarkTheme': isDarkTheme ? 1 : 0,
    };
  }

  factory AppSettings.fromMap(Map<String, dynamic> map) {
    return AppSettings(
      storeName: map['storeName'] as String? ?? 'OpenPOS Store',
      storeAddress: map['storeAddress'] as String? ?? 'вул. Хрещатик, 1, Київ',
      taxId: map['taxId'] as String? ?? '1234567890',
      currencySymbol: map['currencySymbol'] as String? ?? '₴',
      currencyCode: map['currencyCode'] as String? ?? 'UAH',
      taxRate: (map['taxRate'] as num?)?.toDouble() ?? 20.0,
      locale: map['locale'] as String? ?? 'uk',
      receiptFooter: map['receiptFooter'] as String? ?? 'Дякуємо за покупку! Завітайте ще!',
      printerAddress: map['printerAddress'] as String? ?? '192.168.1.100',
      isDarkTheme: (map['isDarkTheme'] as int? ?? 0) == 1,
    );
  }

  @override
  List<Object?> get props => [
        storeName,
        storeAddress,
        taxId,
        currencySymbol,
        currencyCode,
        taxRate,
        locale,
        receiptFooter,
        printerAddress,
        isDarkTheme,
      ];
}
