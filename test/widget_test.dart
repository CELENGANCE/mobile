// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:mobile/screens/dashboard_screen.dart';
import 'package:mobile/main.dart';

void main() {
  testWidgets('opens the login screen', (WidgetTester tester) async {
    await tester.pumpWidget(const CelenganceApp());

    expect(find.text('Welcome Back'), findsOneWidget);
    expect(find.text('Continue'), findsOneWidget);
  });

  testWidgets('hamburger opens the navigation drawer', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: DashboardScreen(
          name: 'Amril',
          goal: 'Rumah',
          price: '100000000',
          duration: '12',
          income: '10000000',
          daily: '100000',
          autoAnalyzeWithAI: false,
        ),
      ),
    );

    expect(find.byType(BottomNavigationBar), findsNothing);
    await tester.tap(find.byTooltip('Buka menu').first);
    await tester.pumpAndSettle();

    expect(find.text('Financial Goals'), findsOneWidget);
    expect(find.text('Transactions'), findsOneWidget);
  });
}
