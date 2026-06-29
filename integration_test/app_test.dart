import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:satthaapp3/main.dart' as app;

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  group('End-to-end App Test', () {
    testWidgets('App starts without errors', (WidgetTester tester) async {
      // Start the application
      app.main();

      // Wait for the app to settle
      await tester.pumpAndSettle(const Duration(seconds: 5));

      // Check if MaterialApp is present, which indicates the app has started
      expect(find.byType(MaterialApp), findsWidgets);
    });
  });
}
