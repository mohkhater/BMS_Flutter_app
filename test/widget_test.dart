import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pos_offline_app/main.dart';

void main() {
  testWidgets('POS screen shows its Arabic title', (WidgetTester tester) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: MyApp(),
      ),
    );

    expect(find.text('نقطة البيع (POS)'), findsOneWidget);
    expect(find.textContaining('ابحث باسم المنتج'), findsOneWidget);
  });
}
