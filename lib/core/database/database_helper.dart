import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _database;

  DatabaseHelper._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('pos_app.db');
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, filePath);

    return await openDatabase(
      path,
      version: 1,
      onCreate: _createDB,
    );
  }

Future<void> _createDB(Database db, int version) async {
    await db.execute('''
      CREATE TABLE products (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        price REAL NOT NULL,
        stockQuantity REAL NOT NULL,
        barcode TEXT,
        updatedAt TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE invoices (
        id TEXT PRIMARY KEY,
        subTotal REAL NOT NULL,
        discount REAL NOT NULL,
        grandTotal REAL NOT NULL,
        paymentMethod TEXT NOT NULL,
        cashierId TEXT NOT NULL,
        deviceId TEXT NOT NULL,
        createdAt TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE invoice_items (
        id TEXT PRIMARY KEY,
        invoiceId TEXT NOT NULL,
        productId TEXT NOT NULL,
        quantity REAL NOT NULL,
        unitPrice REAL NOT NULL,
        totalPrice REAL NOT NULL,
        FOREIGN KEY (invoiceId) REFERENCES invoices (id) ON DELETE CASCADE
      )
    ''');

    // 👈 إضافة منتجات تجريبية أولية عند إنشاء القاعدة
    final now = DateTime.now().toIso8601String();
    await db.insert('products', {
      'id': 'p1',
      'name': 'منتج تجريبي 1',
      'price': 25.5,
      'stockQuantity': 100.0,
      'barcode': '123456789',
      'updatedAt': now,
    });
    await db.insert('products', {
      'id': 'p2',
      'name': 'منتج تجريبي 2',
      'price': 50.0,
      'stockQuantity': 50.0,
      'barcode': '987654321',
      'updatedAt': now,
    });
  }
}