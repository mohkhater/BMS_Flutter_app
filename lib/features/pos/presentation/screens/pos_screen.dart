import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../controllers/cart_controller.dart';
import '../widgets/add_product_dialog.dart';
import '../../domain/entities/invoice.dart';

class PosScreen extends ConsumerWidget {
  const PosScreen({super.key});

  void _showAddProductDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => const AddProductDialog(),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final productsAsync = ref.watch(productsProvider);
    final cartState = ref.watch(cartProvider);
    final cartNotifier = ref.read(cartProvider.notifier);

    return Scaffold(
      appBar: AppBar(
        title: const Text('نقطة البيع (POS)'),
        actions: [
          IconButton(
            
            icon: const Icon(Icons.shopping_bag_outlined),
            tooltip: 'إضافة منتج جديد',
            onPressed: () => _showAddProductDialog(context),
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'تحديث المنتجات',
            onPressed: () => ref.invalidate(productsProvider),
          ),
        ],
      ),
      body: Row(
        children: [
          // ==================== قسم المنتجات (اليسار/الوسط) ====================
          Expanded(
            flex: 3,
            child: productsAsync.when(
              data: (products) {
                if (products.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.inventory_2_outlined, size: 64, color: Colors.grey),
                        const SizedBox(height: 16),
                        const Text('لا توجد منتجات مسجلة في المخزون المحلي'),
                        const SizedBox(height: 12),
                        ElevatedButton.icon(
                          onPressed: () => _showAddProductDialog(context),
                          icon: const Icon(Icons.add),
                          label: const Text('إضافة أول منتج'),
                        ),
                      ],
                    ),
                  );
                }

                return GridView.builder(
                  padding: const EdgeInsets.all(12),
                  gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                    maxCrossAxisExtent: 180,
                    childAspectRatio: 0.85,
                    crossAxisSpacing: 10,
                    mainAxisSpacing: 10,
                  ),
                  itemCount: products.length,
                  itemBuilder: (context, index) {
                    final product = products[index];
                    return Card(
                      elevation: 2,
                      child: InkWell(
                        onTap: () => cartNotifier.addProduct(product),
                        borderRadius: BorderRadius.circular(8),
                        child: Padding(
                          padding: const EdgeInsets.all(8.0),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                product.name,
                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '${product.price.toStringAsFixed(2)} \$',
                                    style: TextStyle(
                                      color: Theme.of(context).primaryColor,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  Text(
                                    'المخزون: ${product.stockQuantity.toInt()}',
                                    style: const TextStyle(fontSize: 12, color: Colors.grey),
                                  ),
                                ],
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
              error: (err, stack) => Center(child: Text('حدث خطأ أثناء جلب المنتجات: $err')),
            ),
          ),

          const VerticalDivider(width: 1, thickness: 1),

          // ==================== قسم سلة البيع (اليمين) ====================
          Expanded(
            flex: 2,
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  color: Theme.of(context).primaryColor.withOpacity(0.05),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('سلة المبيعات', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                      if (cartState.items.isNotEmpty)
                        IconButton(
                          icon: const Icon(Icons.delete_sweep, color: Colors.red),
                          onPressed: () => cartNotifier.clearCart(),
                          tooltip: 'تفرغ السلة',
                        ),
                    ],
                  ),
                ),
                Expanded(
                  child: cartState.items.isEmpty
                      ? const Center(child: Text('السلة فارغة. اضغط على أي منتج لإضافته.'))
                      : ListView.separated(
                          padding: const EdgeInsets.all(8),
                          itemCount: cartState.items.length,
                          separatorBuilder: (context, index) => const Divider(height: 1),
                          itemBuilder: (context, index) {
                            final item = cartState.items[index];
                            return ListTile(
                              dense: true,
                              title: Text(item.product.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                              subtitle: Text('${item.product.price} × ${item.quantity.toInt()} = ${item.totalPrice.toStringAsFixed(2)} \$'),
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  IconButton(
                                    icon: const Icon(Icons.remove_circle_outline, size: 20),
                                    onPressed: () => cartNotifier.updateQuantity(item.id, item.quantity - 1),
                                  ),
                                  Text('${item.quantity.toInt()}'),
                                  IconButton(
                                    icon: const Icon(Icons.add_circle_outline, size: 20),
                                    onPressed: () => cartNotifier.updateQuantity(item.id, item.quantity + 1),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                ),

                // تفاصيل الحساب والدفع
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Theme.of(context).cardColor,
                    boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 4, offset: Offset(0, -2))],
                  ),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('المجموع:'),
                          Text('${cartState.subTotal.toStringAsFixed(2)} \$', style: const TextStyle(fontWeight: FontWeight.bold)),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('الخصم:'),
                          Text('${cartState.discount.toStringAsFixed(2)} \$'),
                        ],
                      ),
                      const Divider(),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('الإجمالي الصافي:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                          Text(
                            '${cartState.grandTotal.toStringAsFixed(2)} \$',
                            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Theme.of(context).primaryColor),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        width: double.infinity,
                        height: 44,
                        child: ElevatedButton(
                          onPressed: cartState.items.isEmpty
                              ? null
                              : () async {
                                  final success = await cartNotifier.checkout(
                                    paymentMethod: PaymentMethod.cash,
                                    cashierId: 'cashier_1',
                                    deviceId: 'pos_dev_01',
                                  );

                                  if (success && context.mounted) {
                                    ref.invalidate(productsProvider); // تحديث المخزون
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(content: Text('تم حفظ الفاتورة وخصم المخزون بنجاح!')),
                                    );
                                  }
                                },
                          child: const Text('إتمام الدفع (نقداً)', style: TextStyle(fontSize: 16)),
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
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showAddProductDialog(context),
        child: const Icon(Icons.add),
      ),
    );
  }
}