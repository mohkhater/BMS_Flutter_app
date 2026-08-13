import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

class DbHelper {
  static Database? _db;

  static Future<Database> get instance async {
    if (_db != null) return _db!;
    _db = await _initDb();
    return _db!;
  }

  static Future<Database> _initDb() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, 'pos_offline.db');

    return await openDatabase(
      path,
      version: 1,
      onCreate: (db, version) async {
        // جدول المنتجات
        await db.execute('''
          CREATE TABLE products (
            id TEXT PRIMARY KEY,
            name TEXT NOT NULL,
            barcode TEXT,
            price REAL NOT NULL,
            costPrice REAL NOT NULL,
            stockQuantity REAL NOT NULL,
            category TEXT NOT NULL,
            isCustom INTEGER NOT NULL,
            updatedAt TEXT NOT NULL
          )
        ''');

        // جدول الفواتير
        await db.execute('''
          CREATE TABLE invoices (
            id TEXT PRIMARY KEY,
            subTotal REAL NOT NULL,
            discount REAL NOT NULL,
            grandTotal REAL NOT NULL,
            paymentMethod TEXT NOT NULL,
            cashierId TEXT NOT NULL,
            deviceId TEXT NOT NULL,
            syncStatus TEXT NOT NULL,
            createdAt TEXT NOT NULL
          )
        ''');

        // جدول بنود الفواتير
        await db.execute('''
          CREATE TABLE invoice_items (
            id TEXT PRIMARY KEY,
            invoiceId TEXT NOT NULL,
            productId TEXT NOT NULL,
            productName TEXT NOT NULL,
            price REAL NOT NULL,
            quantity REAL NOT NULL,
            discount REAL NOT NULL,
            FOREIGN KEY (invoiceId) REFERENCES invoices (id) ON DELETE CASCADE
          )
        ''');
      },
    );
  }
}