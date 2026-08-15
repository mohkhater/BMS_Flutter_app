import 'package:flutter/foundation.dart';
import 'package:path/path.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _database;

  DatabaseHelper._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('pos_database.db');
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    // 🟢 اختيار قاعدة البيانات المناسبة حسب منصة التشغيل
    if (kIsWeb) {
      databaseFactory = databaseFactoryFfiWeb;
    } else if (defaultTargetPlatform == TargetPlatform.windows ||
        defaultTargetPlatform == TargetPlatform.linux ||
        defaultTargetPlatform == TargetPlatform.macOS) {
      sqfliteFfiInit();
      databaseFactory = databaseFactoryFfi;
    }

    final dbPath = await getDatabasesPath();
    final path = join(dbPath, filePath);

    // 🟢 فتح قاعدة البيانات مع تحديد رقم الإصدار (Version 1)
    return await openDatabase(
      path,
      version: 1,
      onCreate: _createDB,
      onConfigure: _onConfigure,
      onUpgrade: _onUpgrade,
    );
  }

  // تفعيل مفاتيح الربط الخارجية لضمان سلامة العلاقات بين الجداول
  Future<void> _onConfigure(Database db) async {
    await db.execute('PRAGMA foreign_keys = ON');
  }

  // 🟢 إنشاء الجداول الأساسية للنظام
  Future<void> _createDB(Database db, int version) async {
    const idType = 'INTEGER PRIMARY KEY AUTOINCREMENT';
    const textType = 'TEXT NOT NULL';
    const textNullable = 'TEXT';
    const numType = 'REAL NOT NULL DEFAULT 0.0';
    const intType = 'INTEGER NOT NULL DEFAULT 0';

    // 1. جدول التصنيفات
    await db.execute('''
      CREATE TABLE categories (
        id $idType,
        name $textType,
        color $textNullable,
        created_at $textNullable
      )
    ''');

    // 2. جدول المنتجات
    await db.execute('''
      CREATE TABLE products (
        id $idType,
        category_id INTEGER,
        barcode TEXT UNIQUE,
        name $textType,
        buy_price $numType,
        sell_price $numType,
        quantity $intType,
        min_quantity INTEGER DEFAULT 5,
        is_active INTEGER DEFAULT 1,
        created_at $textNullable,
        FOREIGN KEY (category_id) REFERENCES categories (id) ON DELETE SET NULL
      )
    ''');

    // 3. جدول الفواتير
    await db.execute('''
      CREATE TABLE invoices (
        id $idType,
        invoice_number TEXT UNIQUE,
        subtotal $numType,
        discount $numType,
        tax $numType,
        total $numType,
        paid_amount $numType,
        change_amount $numType,
        payment_method TEXT DEFAULT 'CASH',
        created_at $textNullable
      )
    ''');

    // 4. جدول تفاصيل الفاتورة
    await db.execute('''
      CREATE TABLE invoice_items (
        id $idType,
        invoice_id INTEGER NOT NULL,
        product_id INTEGER NOT NULL,
        product_name $textType,
        unit_price $numType,
        quantity $intType,
        total_price $numType,
        FOREIGN KEY (invoice_id) REFERENCES invoices (id) ON DELETE CASCADE,
        FOREIGN KEY (product_id) REFERENCES products (id) ON DELETE RESTRICT
      )
    ''');

    // 5. جدول الإعدادات
    await db.execute('''
      CREATE TABLE settings (
        key TEXT PRIMARY KEY,
        value TEXT
      )
    ''');

    // إضافة تصنيف افتراضي عام للنظام
    await db.execute('''
      INSERT INTO categories (name, color, created_at) 
      VALUES ('عام', '#4CAF50', '${DateTime.now().toIso8601String()}')
    ''');
  }

  // 🟢 مرونة التحديث المستقبلي (تُنفذ عند رفع رقم الإصدار في المستقبل)
  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      // مثال للتحديث المستقبلي: إمكانية إضافة أعمدة دون إزالة البيانات القديمة
      // await db.execute('ALTER TABLE products ADD COLUMN image_path TEXT;');
    }
  }

  Future<void> close() async {
    final db = await instance.database;
    db.close();
  }
}