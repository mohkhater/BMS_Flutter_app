import 'package:equatable/equatable.dart';
import 'product.dart';

class CartItem extends Equatable {
  final String id;
  final Product product;
  final double quantity;
  final double discount;

  const CartItem({
    required this.id,
    required this.product,
    required this.quantity,
    this.discount = 0.0,
  });

  double get totalPrice {
    final total = (product.price * quantity) - discount;
    return total > 0 ? total : 0.0;
  }

  CartItem copyWith({
    String? id,
    Product? product,
    double? quantity,
    double? discount,
  }) {
    return CartItem(
      id: id ?? this.id,
      product: product ?? this.product,
      quantity: quantity ?? this.quantity,
      discount: discount ?? this.discount,
    );
  }

  @override
  List<Object?> get props => [id, product, quantity, discount];
}