import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'core/database/database_helper.dart';
import 'features/pos/presentation/screens/pos_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // 🔴 سطر مؤقت لحذف قاعدة البيانات القديمة المكسورة مرة واحدة
  if (kIsWeb) {
    // للويب لا يلزم الحذف بالطريقة هذه
  } else if (defaultTargetPlatform == TargetPlatform.windows ||
      defaultTargetPlatform == TargetPlatform.linux ||
      defaultTargetPlatform == TargetPlatform.macOS) {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  }

  try {
    final dbPath = await getDatabasesPath();
    await deleteDatabase(join(dbPath, 'pos_database.db'));
    
    final db = await DatabaseHelper.instance.database;
    debugPrint('🟢 تم إعادة إنشاء قاعدة البيانات بنجاح: ${db.path}');
  } catch (e) {
    debugPrint('🔴 خطأ أثناء التهيئة: $e');
  }

  runApp(
    const ProviderScope(
      child: MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'نقطة البيع (POS)',
      locale: const Locale('ar', 'AE'),
      supportedLocales: const [
        Locale('ar', 'AE'),
      ],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      theme: ThemeData(
        primarySwatch: Colors.blue,
        useMaterial3: true,
      ),
      home: const PosScreen(),
    );
  }
}