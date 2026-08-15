import 'package:flutter/foundation.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import '../../../core/database/database_helper.dart';

// موديل سريع ومحلي للمنتج لدعم Return Type
class Product {
  final int? id;
  final String name;
  final double price;
  final int stockQuantity;
  final String? barcode;

  Product({
    this.id,
    required this.name,
    required this.price,
    required this.stockQuantity,
    this.barcode,
  });

  factory Product.fromMap(Map<String, dynamic> map) {
    return Product(
      id: map['id'] as int?,
      name: map['name'] as String,
      price: (map['sell_price'] as num).toDouble(),
      stockQuantity: map['quantity'] as int,
      barcode: map['barcode'] as String?,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'name': name,
      'sell_price': price,
      'quantity': stockQuantity,
      'barcode': barcode,
    };
  }
}

class PosRepository {
  final DatabaseHelper _dbHelper = DatabaseHelper.instance;

  // ==========================================
  // 1. إدارة المنتجات (Products Operations)
  // ==========================================

  /// جلب جميع المنتجات الفعالة وإرجاعها كقائمة من Product Objects
  Future<List<Product>> getProducts() async {
    try {
      final db = await _dbHelper.database;
      final List<Map<String, dynamic>> maps = await db.query(
        'products',
        where: 'is_active = ?',
        whereArgs: [1],
        orderBy: 'id DESC',
      );

      return maps.map((map) => Product.fromMap(map)).toList();
    } catch (e) {
      debugPrint('🔴 خطأ أثناء جلب المنتجات: $e');
      rethrow;
    }
  }

  /// إضافة منتج جديد (الاسم الأصلي)
  Future<int> addProduct({
    required String name,
    required double price,
    required int quantity,
    String? barcode,
    int? categoryId,
  }) async {
    try {
      final db = await _dbHelper.database;

      final productData = {
        'name': name,
        'sell_price': price,
        'buy_price': price * 0.7,
        'quantity': quantity,
        'barcode': (barcode != null && barcode.trim().isNotEmpty) ? barcode.trim() : null,
        'category_id': categoryId ?? 1,
        'is_active': 1,
        'created_at': DateTime.now().toIso8601String(),
      };

      final id = await db.insert(
        'products',
        productData,
        conflictAlgorithm: ConflictAlgorithm.replace,
      );

      debugPrint('🟢 تم إضافة المنتج بنجاح برقم: $id');
      return id;
    } catch (e) {
      debugPrint('🔴 خطأ أثناء إضافة المنتج: $e');
      rethrow;
    }
  }

/// 🟢 استقبال إضافة المنتج بمرونة من Dialog
  Future<int> saveProduct(dynamic product) async {
    try {
      String name = '';
      double price = 0.0;
      int quantity = 0;
      String? barcode;

      // 1. إذا كان الكائن المرسل Map
      if (product is Map) {
        name = product['name'] ?? '';
        price = (product['sell_price'] ?? product['price'] as num? ?? 0.0).toDouble();
        quantity = (product['quantity'] ?? product['stockQuantity'] as num? ?? 0).toInt();
        barcode = product['barcode']?.toString();
      } 
      // 2. إذا كان الكائن Model محلي (Product Object)
      else if (product is Product) {
        name = product.name;
        price = product.price;
        quantity = product.stockQuantity;
        barcode = product.barcode;
      } 
      // 3. إذا كان الكائن Model آخر مخصص في مشروعك
      else {
        try {
          name = product.name.toString();
          price = (product.price as num).toDouble();
          quantity = ((product.stockQuantity ?? product.quantity) as num).toInt();
          barcode = product.barcode?.toString();
        } catch (e) {
          throw Exception('فشل في قراءة بيانات المنتج: $e');
        }
      }

      // إرسال البيانات لدالة الإضافة في قاعدة البيانات
      return await addProduct(
        name: name,
        price: price,
        quantity: quantity,
        barcode: barcode,
      );
    } catch (e) {
      debugPrint('🔴 خطأ داخل saveProduct: $e');
      rethrow;
    }
  }

  // ==========================================
  // 2. إدارة الفواتير والمبيعات (Invoices & Checkout)
  // ==========================================

  /// إنشاء وحفظ الفاتورة
  Future<int> createInvoice({
    required double subtotal,
    required double discount,
    required double tax,
    required double total,
    required double paidAmount,
    required double changeAmount,
    required List<Map<String, dynamic>> items,
    String paymentMethod = 'CASH',
  }) async {
    final db = await _dbHelper.database;

    return await db.transaction((txn) async {
      final String invoiceNumber = 'INV-${DateTime.now().millisecondsSinceEpoch}';

      final invoiceId = await txn.insert('invoices', {
        'invoice_number': invoiceNumber,
        'subtotal': subtotal,
        'discount': discount,
        'tax': tax,
        'total': total,
        'paid_amount': paidAmount,
        'change_amount': changeAmount,
        'payment_method': paymentMethod,
        'created_at': DateTime.now().toIso8601String(),
      });

      for (var item in items) {
        final int productId = item['product_id'] ?? item['id'];
        final int quantitySold = item['quantity'];
        final double unitPrice = (item['unit_price'] ?? item['price'] as num).toDouble();

        await txn.insert('invoice_items', {
          'invoice_id': invoiceId,
          'product_id': productId,
          'product_name': item['product_name'] ?? item['name'],
          'unit_price': unitPrice,
          'quantity': quantitySold,
          'total_price': unitPrice * quantitySold,
        });

        await txn.rawUpdate('''
          UPDATE products 
          SET quantity = quantity - ? 
          WHERE id = ?
        ''', [quantitySold, productId]);
      }

      debugPrint('🟢 تم حفظ الفاتورة بنجاح رقم: $invoiceId');
      return invoiceId;
    });
  }

  /// 🟢 Alias لحل خطأ cart_controller.dart: ربط saveInvoice بـ createInvoice
  Future<int> saveInvoice({
    double subtotal = 0.0,
    double discount = 0.0,
    double tax = 0.0,
    required double total,
    required double paidAmount,
    required double changeAmount,
    required List<Map<String, dynamic>> items,
    String paymentMethod = 'CASH',
  }) async {
    return await createInvoice(
      subtotal: subtotal == 0.0 ? total : subtotal,
      discount: discount,
      tax: tax,
      total: total,
      paidAmount: paidAmount,
      changeAmount: changeAmount,
      items: items,
      paymentMethod: paymentMethod,
    );
  }
}