import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:satthaapp3/core/widgets/offline_screen.dart';

void main() {
  group('OfflineScreen & OfflineBanner Widget Tests', () {
    testWidgets('OfflineScreen renders texts correctly without retry button', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(const MaterialApp(home: OfflineScreen()));

      // Verify that the widget renders the correct text
      expect(find.text('لا يوجد اتصال بالإنترنت'), findsOneWidget);
      expect(
        find.text('يرجى التحقق من اتصالك بالإنترنت والمحاولة مرة أخرى'),
        findsOneWidget,
      );
      expect(
        find.byType(ElevatedButton),
        findsNothing,
      ); // No retry button as onRetry is null
    });

    testWidgets('OfflineScreen renders retry button when onRetry is provided', (
      WidgetTester tester,
    ) async {
      bool retryPressed = false;
      await tester.pumpWidget(
        MaterialApp(
          home: OfflineScreen(
            onRetry: () {
              retryPressed = true;
            },
          ),
        ),
      );

      final buttonFinder = find.text('إعادة المحاولة');
      expect(buttonFinder, findsOneWidget);
      expect(find.text('إعادة المحاولة'), findsOneWidget);

      await tester.tap(buttonFinder);
      await tester.pump();

      expect(retryPressed, isTrue);
    });

    testWidgets('OfflineBanner renders correctly', (WidgetTester tester) async {
      await tester.pumpWidget(
        const MaterialApp(home: Scaffold(body: OfflineBanner())),
      );

      expect(find.byType(OfflineBanner), findsOneWidget);
      expect(find.byIcon(Icons.wifi_off), findsOneWidget);
      expect(find.text('لا يوجد اتصال بالإنترنت'), findsOneWidget);
    });
  });
}
