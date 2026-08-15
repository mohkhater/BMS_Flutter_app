import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

// 🟢 استيراد موحد لتجنب تعارض أنواع Product
import '../../data/pos_repository.dart';
import '../controllers/cart_controller.dart';
import '../widgets/add_product_dialog.dart';

class PosScreen extends ConsumerStatefulWidget {
  const PosScreen({super.key});

  @override
  ConsumerState<PosScreen> createState() => _PosScreenState();
}

class _PosScreenState extends ConsumerState<PosScreen> {
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _keyboardFocusNode = FocusNode();
  String _searchQuery = '';

  @override
  void dispose() {
    _searchController.dispose();
    _keyboardFocusNode.dispose();
    super.dispose();
  }

  // 🟢 الاستماع لمدخلات قارئ الباركود
  void _handleKeyEvent(KeyEvent event) {
    if (event is KeyDownEvent) {
      if (event.logicalKey == LogicalKeyboardKey.enter) {
        _processBarcodeScan();
      }
    }
  }

  // 🟢 معالجة الرمز الممسوح بالباركود (خالية تماماً من الأخطاء)
  void _processBarcodeScan() async {
    final code = _searchController.text.trim();
    if (code.isEmpty) return;

    final productsAsync = ref.read(productsStreamProvider);

    productsAsync.whenData((products) {
      dynamic matchedProduct;

      // البحث عن المنتج بالباركود المطابق
      for (final p in products) {
        if (p.barcode != null && p.barcode.toString().trim() == code) {
          matchedProduct = p;
          break;
        }
      }

      if (matchedProduct != null) {
        // 1. إضافة المنتج الموجود مباشرة للسلة
        ref.read(cartProvider.notifier).addProduct(matchedProduct);
        SystemSound.play(SystemSoundType.click);
        _searchController.clear();
        setState(() => _searchQuery = '');

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('تمت إضافة: ${matchedProduct.name}'),
            duration: const Duration(seconds: 1),
            backgroundColor: Colors.green,
          ),
        );
      } else if (code.length >= 3) {
        // 2. إذا لم يكن مسجلاً، فتح نافذة الإضافة مع الباركود تلقائياً
        _searchController.clear();
        setState(() => _searchQuery = '');

        showDialog(
          context: context,
          builder: (context) => AddProductDialog(initialBarcode: code),
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final productsAsync = ref.watch(productsStreamProvider);
    final cartState = ref.watch(cartProvider);
    final cartNotifier = ref.read(cartProvider.notifier);

    return KeyboardListener(
      focusNode: _keyboardFocusNode,
      autofocus: true,
      onKeyEvent: _handleKeyEvent,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('نقطة البيع (POS)'),
          actions: [
            IconButton(
              icon: const Icon(Icons.refresh),
              onPressed: () => ref.invalidate(productsStreamProvider),
            ),
            IconButton(
              icon: const Icon(Icons.add_shopping_cart),
              onPressed: () {
                showDialog(
                  context: context,
                  builder: (context) => const AddProductDialog(),
                );
              },
            ),
          ],
        ),
        body: Row(
          children: [
            // ==================== 1. قسم المنتجات والبحث ====================
            Expanded(
              flex: 3,
              child: Column(
                children: [
                  // شريط البحث والباركود
                  Padding(
                    padding: const EdgeInsets.all(12.0),
                    child: TextField(
                      controller: _searchController,
                      autofocus: true,
                      decoration: InputDecoration(
                        hintText: 'ابحث باسم المنتج أو امسح الباركود مباشرة...',
                        prefixIcon: const Icon(Icons.qr_code_scanner),
                        suffixIcon: _searchController.text.isNotEmpty
                            ? IconButton(
                                icon: const Icon(Icons.clear),
                                onPressed: () {
                                  _searchController.clear();
                                  setState(() => _searchQuery = '');
                                },
                              )
                            : null,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                        filled: true,
                        fillColor: Colors.grey.shade100,
                      ),
                      onChanged: (value) {
                        setState(() {
                          _searchQuery = value.trim().toLowerCase();
                        });
                      },
                      onSubmitted: (_) => _processBarcodeScan(),
                    ),
                  ),

                  // قائمة المنتجات
                  Expanded(
                    child: productsAsync.when(
                      data: (products) {
                        final filteredProducts = products.where((p) {
                          final nameMatch = p.name.toString().toLowerCase().contains(_searchQuery);
                          final barcodeMatch = p.barcode != null && p.barcode.toString().toLowerCase().contains(_searchQuery);
                          return nameMatch || barcodeMatch;
                        }).toList();

                        if (filteredProducts.isEmpty) {
                          return Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Icon(Icons.search_off, size: 64, color: Colors.grey),
                                const SizedBox(height: 12),
                                Text(
                                  _searchQuery.isEmpty
                                      ? 'لا توجد منتجات مسجلة في المخزن'
                                      : 'لم يتم العثور على منتج يطابق "$_searchQuery"',
                                ),
                              ],
                            ),
                          );
                        }

                        return GridView.builder(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 3,
                            childAspectRatio: 1.1,
                            crossAxisSpacing: 10,
                            mainAxisSpacing: 10,
                          ),
                          itemCount: filteredProducts.length,
                          itemBuilder: (context, index) {
                            final product = filteredProducts[index];
                            return Card(
                              elevation: 2,
                              child: InkWell(
                                onTap: () => cartNotifier.addProduct(product),
                                child: Padding(
                                  padding: const EdgeInsets.all(8.0),
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Text(
                                        product.name.toString(),
                                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                                        textAlign: TextAlign.center,
                                        maxLines: 2,
                                      ),
                                      const SizedBox(height: 6),
                                      Text(
                                        '${product.price.toStringAsFixed(2)} \$',
                                        style: TextStyle(
                                          color: Theme.of(context).primaryColor,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        'المتوفر: ${product.stockQuantity}',
                                        style: const TextStyle(fontSize: 12, color: Colors.grey),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            );
                          },
                        );
                      },
                      loading: () => const Center(child: CircularProgressIndicator()),
                      error: (err, stack) => Center(child: Text('حدث خطأ: $err')),
                    ),
                  ),
                ],
              ),
            ),

            const VerticalDivider(width: 1),

            // ==================== 2. قسم سلة المبيعات والفاتورة ====================
            Expanded(
              flex: 2,
              child: Column(
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    color: Theme.of(context).primaryColor.withOpacity(0.1),
                    child: const Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('سلة المبيعات', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                        Icon(Icons.shopping_bag_outlined),
                      ],
                    ),
                  ),
                  Expanded(
                    child: cartState.items.isEmpty
                        ? const Center(child: Text('السلة فارغة. اضغط على أي منتج أو امسح الباركود.'))
                        : ListView.separated(
                            itemCount: cartState.items.length,
                            separatorBuilder: (context, index) => const Divider(height: 1),
                            itemBuilder: (context, index) {
                              final item = cartState.items[index];
                              return ListTile(
                                title: Text(item.product.name.toString()),
                                subtitle: Text('${item.product.price.toStringAsFixed(2)} \$ × ${item.quantity}'),
                                trailing: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      '${item.totalPrice.toStringAsFixed(2)} \$',
                                      style: const TextStyle(fontWeight: FontWeight.bold),
                                    ),
                                    const SizedBox(width: 8),
                                    IconButton(
                                      icon: const Icon(Icons.remove_circle_outline, color: Colors.red),
                                      onPressed: () {
                                        if (item.product.id != null) {
                                          cartNotifier.decreaseQuantity(item.product.id!);
                                        }
                                      },
                                    ),
                                    IconButton(
                                      icon: const Icon(Icons.add_circle_outline, color: Colors.green),
                                      onPressed: () => cartNotifier.addProduct(item.product),
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                  ),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      boxShadow: [
                        BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, -3)),
                      ],
                    ),
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text('المجموع الفرعي:'),
                            Text('${cartState.subtotal.toStringAsFixed(2)} \$'),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text('الخصم:'),
                            Text('${cartState.discount.toStringAsFixed(2)} \$'),
                          ],
                        ),
                        const Divider(height: 20),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text('الإجمالي الكلي:', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                            Text(
                              '${cartState.total.toStringAsFixed(2)} \$',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: Theme.of(context).primaryColor,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        SizedBox(
                          width: double.infinity,
                          height: 48,
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.green,
                              foregroundColor: Colors.white,
                            ),
                            onPressed: cartState.items.isEmpty || cartState.isLoading
                                ? null
                                : () async {
                                    final success = await cartNotifier.checkout(
                                      paidAmount: cartState.total,
                                      paymentMethod: 'CASH',
                                    );

                                    if (success && context.mounted) {
                                      ref.invalidate(productsStreamProvider);
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        const SnackBar(content: Text('تم إتمام عملية البيع وحفظ الفاتورة بنجاح!')),
                                      );
                                    }
                                  },
                            child: cartState.isLoading
                                ? const CircularProgressIndicator(color: Colors.white)
                                : const Text('إتمام الدفع (كاش)', style: TextStyle(fontSize: 16)),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}