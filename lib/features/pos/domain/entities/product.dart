import 'package:equatable/equatable.dart';

class Product extends Equatable {
  final String id;
  final String name;
  final String? barcode;
  final double price;
  final double costPrice;
  final double stockQuantity;
  final String category;
  final bool isCustom;
  final DateTime updatedAt;

  const Product({
    required this.id,
    required this.name,
    this.barcode,
    required this.price,
    this.costPrice = 0.0,
    required this.stockQuantity,
    this.category = 'عام',
    this.isCustom = false,
    required this.updatedAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'barcode': barcode,
      'price': price,
      'costPrice': costPrice,
      'stockQuantity': stockQuantity,
      'category': category,
      'isCustom': isCustom ? 1 : 0,
      'updatedAt': updatedAt.toIso8601String(),
    };
  }

  factory Product.fromMap(Map<String, dynamic> map) {
    return Product(
      id: map['id'] as String,
      name: map['name'] as String,
      barcode: map['barcode'] as String?,
      price: (map['price'] as num).toDouble(),
      costPrice: (map['costPrice'] as num).toDouble(),
      stockQuantity: (map['stockQuantity'] as num).toDouble(),
      category: map['category'] as String,
      isCustom: (map['isCustom'] as int) == 1,
      updatedAt: DateTime.parse(map['updatedAt'] as String),
    );
  }

  @override
  List<Object?> get props => [id, name, barcode, price, costPrice, stockQuantity, category, isCustom, updatedAt];
}