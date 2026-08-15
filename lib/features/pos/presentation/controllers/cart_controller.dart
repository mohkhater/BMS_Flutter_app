import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/pos_repository.dart';

// 🟢 نموذج عنصر السلة (Cart Item Model)
class CartItem {
  final Product product;
  int quantity;

  CartItem({
    required this.product,
    this.quantity = 1,
  });

  double get totalPrice => product.price * quantity;

  Map<String, dynamic> toMap() {
    return {
      'product_id': product.id,
      'product_name': product.name,
      'unit_price': product.price,
      'quantity': quantity,
      'total_price': totalPrice,
    };
  }
}

// 🟢 حالة السلة (Cart State)
class CartState {
  final List<CartItem> items;
  final double discount;
  final double taxRate; // نسبة الضريبة مثلاً 0.15 لـ 15%
  final bool isLoading;
  final String? errorMessage;

  CartState({
    this.items = const [],
    this.discount = 0.0,
    this.taxRate = 0.0,
    this.isLoading = false,
    this.errorMessage,
  });

  // حساب المجموع الفرعي (قبل الخصم والضريبة)
  double get subtotal => items.fold(0.0, (sum, item) => sum + item.totalPrice);

  // حساب مبلغ الضريبة
  double get taxAmount => (subtotal - discount) * taxRate;

  // حساب الإجمالي النهائي
  double get total {
    final calculated = (subtotal - discount) + taxAmount;
    return calculated < 0 ? 0.0 : calculated;
  }

  // عدد العناصر الكلي في السلة
  int get totalQuantity => items.fold(0, (sum, item) => sum + item.quantity);

  CartState copyWith({
    List<CartItem>? items,
    double? discount,
    double? taxRate,
    bool? isLoading,
    String? errorMessage,
  }) {
    return CartState(
      items: items ?? this.items,
      discount: discount ?? this.discount,
      taxRate: taxRate ?? this.taxRate,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: errorMessage,
    );
  }
}

// 🟢 المتحكم بـ السلة (Cart Notifier)
class CartNotifier extends StateNotifier<CartState> {
  final PosRepository _repository;

  CartNotifier(this._repository) : super(CartState());

  /// إضافة منتج إلى السلة
  void addProduct(Product product) {
    final existingIndex = state.items.indexWhere((item) => item.product.id == product.id);

    if (existingIndex >= 0) {
      // إذا كان المنتج موجوداً مسبقاً، نزيد الكمية
      final updatedItems = List<CartItem>.from(state.items);
      updatedItems[existingIndex].quantity += 1;
      state = state.copyWith(items: updatedItems);
    } else {
      // إذا كان منتجاً جديداً، نضيفه للسلة
      state = state.copyWith(
        items: [...state.items, CartItem(product: product, quantity: 1)],
      );
    }
  }

  /// تقليل كمية منتج في السلة
  void decreaseQuantity(int productId) {
    final existingIndex = state.items.indexWhere((item) => item.product.id == productId);

    if (existingIndex >= 0) {
      final updatedItems = List<CartItem>.from(state.items);
      if (updatedItems[existingIndex].quantity > 1) {
        updatedItems[existingIndex].quantity -= 1;
        state = state.copyWith(items: updatedItems);
      } else {
        // إذا أصبحت الكمية 0 نحدد إزالته
        removeItem(productId);
      }
    }
  }

  /// إزالة منتج بالكامل من السلة
  void removeItem(int productId) {
    final updatedItems = state.items.where((item) => item.product.id != productId).toList();
    state = state.copyWith(items: updatedItems);
  }

  /// تطبيق خصم على الفاتورة
  void setDiscount(double discount) {
    state = state.copyWith(discount: discount);
  }

  /// تحديد نسبة الضريبة
  void setTaxRate(double rate) {
    state = state.copyWith(taxRate: rate);
  }

  /// تفريغ السلة بالكامل
  void clearCart() {
    state = CartState();
  }

  /// إتمام عملية البيع وحفظ الفاتورة
  Future<bool> checkout({
    required double paidAmount,
    String paymentMethod = 'CASH',
  }) async {
    if (state.items.isEmpty) {
      state = state.copyWith(errorMessage: 'السلة فارغة!');
      return false;
    }

    if (paidAmount < state.total) {
      state = state.copyWith(errorMessage: 'المبلغ المدفوع أقل من الإجمالي!');
      return false;
    }

    state = state.copyWith(isLoading: true, errorMessage: null);

    try {
      final changeAmount = paidAmount - state.total;
      final itemsMap = state.items.map((e) => e.toMap()).toList();

      await _repository.saveInvoice(
        subtotal: state.subtotal,
        discount: state.discount,
        tax: state.taxAmount,
        total: state.total,
        paidAmount: paidAmount,
        changeAmount: changeAmount,
        items: itemsMap,
        paymentMethod: paymentMethod,
      );

      // إعادة تعيين السلة بعد نجاح الحفظ
      clearCart();
      return true;
    } catch (e) {
      debugPrint('🔴 خطأ أثناء إتمام الفاتورة: $e');
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'حدث خطأ أثناء حفظ الفاتورة',
      );
      return false;
    }
  }
}

// 🟢 الموفر الخاص بالـ Repository
final posRepositoryProvider = Provider<PosRepository>((ref) {
  return PosRepository();
});

// 🟢 الموفر الخاص بـ CartNotifier
final cartProvider = StateNotifierProvider<CartNotifier, CartState>((ref) {
  final repository = ref.watch(posRepositoryProvider);
  return CartNotifier(repository);
});

// 🟢 الموفر الخاص بجلب قائمة المنتجات
final productsStreamProvider = FutureProvider<List<Product>>((ref) async {
  final repository = ref.watch(posRepositoryProvider);
  return await repository.getProducts();
});