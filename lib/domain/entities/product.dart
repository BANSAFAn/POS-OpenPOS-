import 'package:equatable/equatable.dart';

class Product extends Equatable {
  final String id;
  final String name;
  final String barcode;
  final String category;
  final double price;
  final double cost;
  final double stockQuantity;
  final String unit; // 'pcs', 'kg', 'liter'
  final String? imageUrl;
  final bool isTaxable;
  final String? colorHex;

  const Product({
    required this.id,
    required this.name,
    required this.barcode,
    required this.category,
    required this.price,
    this.cost = 0.0,
    this.stockQuantity = 0.0,
    this.unit = 'pcs',
    this.imageUrl,
    this.isTaxable = true,
    this.colorHex,
  });

  Product copyWith({
    String? id,
    String? name,
    String? barcode,
    String? category,
    double? price,
    double? cost,
    double? stockQuantity,
    String? unit,
    String? imageUrl,
    bool? isTaxable,
    String? colorHex,
  }) {
    return Product(
      id: id ?? this.id,
      name: name ?? this.name,
      barcode: barcode ?? this.barcode,
      category: category ?? this.category,
      price: price ?? this.price,
      cost: cost ?? this.cost,
      stockQuantity: stockQuantity ?? this.stockQuantity,
      unit: unit ?? this.unit,
      imageUrl: imageUrl ?? this.imageUrl,
      isTaxable: isTaxable ?? this.isTaxable,
      colorHex: colorHex ?? this.colorHex,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'barcode': barcode,
      'category': category,
      'price': price,
      'cost': cost,
      'stock_quantity': stockQuantity,
      'unit': unit,
      'image_url': imageUrl,
      'is_taxable': isTaxable ? 1 : 0,
      'color_hex': colorHex,
    };
  }

  factory Product.fromMap(Map<String, dynamic> map) {
    return Product(
      id: map['id'] as String,
      name: map['name'] as String,
      barcode: map['barcode'] as String? ?? '',
      category: map['category'] as String? ?? 'General',
      price: (map['price'] as num).toDouble(),
      cost: (map['cost'] as num?)?.toDouble() ?? 0.0,
      stockQuantity: (map['stock_quantity'] as num?)?.toDouble() ?? 0.0,
      unit: map['unit'] as String? ?? 'pcs',
      imageUrl: map['image_url'] as String?,
      isTaxable: (map['is_taxable'] as int? ?? 1) == 1,
      colorHex: map['color_hex'] as String?,
    );
  }

  @override
  List<Object?> get props => [
        id,
        name,
        barcode,
        category,
        price,
        cost,
        stockQuantity,
        unit,
        imageUrl,
        isTaxable,
        colorHex,
      ];
}
