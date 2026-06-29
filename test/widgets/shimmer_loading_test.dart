import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:satthaapp3/core/widgets/shimmer_loading.dart';

void main() {
  group('ShimmerLoading Widget Tests', () {
    testWidgets('ShimmerLoading renders correctly', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(body: ShimmerLoading(width: 100, height: 20)),
        ),
      );

      // Verify that the widget renders without error
      expect(find.byType(ShimmerLoading), findsOneWidget);
    });

    testWidgets('ShimmerCard renders correctly', (WidgetTester tester) async {
      await tester.pumpWidget(
        const MaterialApp(home: Scaffold(body: ShimmerCard())),
      );

      // Verify that the ShimmerCard renders
      expect(find.byType(ShimmerCard), findsOneWidget);
      // It should contain multiple ShimmerLoading widgets for title and subtitle lines
      expect(find.byType(ShimmerLoading), findsWidgets);
    });

    testWidgets('ShimmerList renders the correct number of items', (
      WidgetTester tester,
    ) async {
      const itemCount = 3;
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(body: ShimmerList(itemCount: itemCount)),
        ),
      );

      // Verify that the list renders
      expect(find.byType(ShimmerList), findsOneWidget);
      // Verify that the correct number of ShimmerCards are rendered
      expect(find.byType(ShimmerCard), findsNWidgets(itemCount));
    });
  });
}
