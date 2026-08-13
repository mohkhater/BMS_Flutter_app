import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:uuid/uuid.dart';
import '../../domain/entities/cart_item.dart';
import '../../domain/entities/product.dart';
import '../../domain/entities/invoice.dart';
import '../../domain/repositories/i_pos_repository.dart';
import '../../data/pos_repository.dart';

final posRepositoryProvider = Provider<IPOSRepository>((ref) {
  return POSRepository();
});

class CartState {
  final List<CartItem> items;
  final double discount;

  CartState({this.items = const [], this.discount = 0.0});

  double get subTotal => items.fold(0.0, (sum, item) => sum + item.totalPrice);
  double get grandTotal => (subTotal - discount) > 0 ? (subTotal - discount) : 0.0;

  CartState copyWith({List<CartItem>? items, double? discount}) {
    return CartState(
      items: items ?? this.items,
      discount: discount ?? this.discount,
    );
  }
}

class CartNotifier extends StateNotifier<CartState> {
  final IPOSRepository _repository;
  final _uuid = const Uuid();

  CartNotifier(this._repository) : super(CartState());

  void addProduct(Product product) {
    final index = state.items.indexWhere((item) => item.product.id == product.id);

    if (index >= 0) {
      final existingItem = state.items[index];
      final updatedItems = List<CartItem>.from(state.items);
      updatedItems[index] = existingItem.copyWith(quantity: existingItem.quantity + 1);
      state = state.copyWith(items: updatedItems);
    } else {
      final newItem = CartItem(
        id: _uuid.v4(),
        product: product,
        quantity: 1,
      );
      state = state.copyWith(items: [...state.items, newItem]);
    }
  }

  void updateQuantity(String cartItemId, double quantity) {
    if (quantity <= 0) {
      removeItem(cartItemId);
      return;
    }
    final updatedItems = state.items.map((item) {
      if (item.id == cartItemId) {
        return item.copyWith(quantity: quantity);
      }
      return item;
    }).toList();

    state = state.copyWith(items: updatedItems);
  }

  void removeItem(String cartItemId) {
    state = state.copyWith(
      items: state.items.where((item) => item.id != cartItemId).toList(),
    );
  }

  void clearCart() {
    state = CartState();
  }

  Future<bool> checkout({required PaymentMethod paymentMethod, required String cashierId, required String deviceId}) async {
    if (state.items.isEmpty) return false;

    final invoice = Invoice(
      id: _uuid.v4(),
      items: state.items,
      subTotal: state.subTotal,
      discount: state.discount,
      grandTotal: state.grandTotal,
      paymentMethod: paymentMethod,
      cashierId: cashierId,
      deviceId: deviceId,
      createdAt: DateTime.now(),
    );

    await _repository.saveInvoice(invoice);
    clearCart();
    return true;
  }
}

final cartProvider = StateNotifierProvider<CartNotifier, CartState>((ref) {
  final repository = ref.watch(posRepositoryProvider);
  return CartNotifier(repository);
});

final productsProvider = FutureProvider<List<Product>>((ref) async {
  final repository = ref.watch(posRepositoryProvider);
  return await repository.getProducts();
});