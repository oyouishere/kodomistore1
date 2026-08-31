// Basic Flutter widget test for Grocery Mart Expense app.

import 'package:flutter_test/flutter_test.dart';
import 'package:dodomartv2/main.dart';

void main() {
  testWidgets('App load test', (WidgetTester tester) async {
    // Build our app and trigger a frame.
    await tester.pumpWidget(const GroceryMartApp());

    // Verify that the main app title is rendered.
    expect(find.text('Grocery Mart Catalog'), findsOneWidget);
  });
}
