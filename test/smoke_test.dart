import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:traydrop/app.dart';

void main() {
  testWidgets('TrayDropApp renders home shell', (WidgetTester tester) async {
    await tester.pumpWidget(const ProviderScope(child: TrayDropApp()));
    await tester.pumpAndSettle();
    expect(find.text('TrayDrop'), findsWidgets);
  });
}
