import 'package:sqflite/sqflite.dart'; // 👈 أضف هذا السطر
import '../domain/entities/invoice.dart';
import '../domain/entities/product.dart';
import '../domain/repositories/i_pos_repository.dart';
import '../../../core/database/database_helper.dart';

class POSRepository implements IPOSRepository {
  final DatabaseHelper _dbHelper = DatabaseHelper.instance;

  @override
  Future<List<Product>> getProducts() async {
    final db = await _dbHelper.database;
    final result = await db.query('products');

    return result.map((json) => Product(
      id: json['id'] as String,
      name: json['name'] as String,
      price: (json['price'] as num).toDouble(),
      stockQuantity: (json['stockQuantity'] as num).toDouble(),
      updatedAt: DateTime.parse(json['updatedAt'] as String),
    )).toList();
  }

  @override
  Future<Product?> getProductByBarcode(String barcode) async {
    final db = await _dbHelper.database;
    final result = await db.query(
      'products',
      where: 'barcode = ?',
      whereArgs: [barcode],
    );

    if (result.isNotEmpty) {
      final json = result.first;
      return Product(
        id: json['id'] as String,
        name: json['name'] as String,
        price: (json['price'] as num).toDouble(),
        stockQuantity: (json['stockQuantity'] as num).toDouble(),
        updatedAt: DateTime.parse(json['updatedAt'] as String),
      );
    }
    return null;
  }

  @override
  Future<void> saveProduct(Product product) async {
    final db = await _dbHelper.database;
    await db.insert(
      'products',
      {
        'id': product.id,
        'name': product.name,
        'price': product.price,
        'stockQuantity': product.stockQuantity,
        'updatedAt': product.updatedAt.toIso8601String(),
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  @override
  Future<void> saveInvoice(Invoice invoice) async {
    final db = await _dbHelper.database;

    await db.transaction((txn) async {
      await txn.insert('invoices', {
        'id': invoice.id,
        'subTotal': invoice.subTotal,
        'discount': invoice.discount,
        'grandTotal': invoice.grandTotal,
        'paymentMethod': invoice.paymentMethod.name,
        'cashierId': invoice.cashierId,
        'deviceId': invoice.deviceId,
        'createdAt': invoice.createdAt.toIso8601String(),
      });

      for (final item in invoice.items) {
        await txn.insert('invoice_items', {
          'id': item.id,
          'invoiceId': invoice.id,
          'productId': item.product.id,
          'quantity': item.quantity,
          'unitPrice': item.product.price,
          'totalPrice': item.totalPrice,
        });

        await txn.rawUpdate('''
          UPDATE products 
          SET stockQuantity = stockQuantity - ? 
          WHERE id = ?
        ''', [item.quantity, item.product.id]);
      }
    });
  }
}