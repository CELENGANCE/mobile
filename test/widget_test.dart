// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:mobile/Screens/dashboard_screen.dart';
import 'package:mobile/main.dart';

void main() {
  testWidgets('opens the login screen', (WidgetTester tester) async {
    await tester.pumpWidget(const CelenganceApp());
    await tester.pump(const Duration(milliseconds: 2600));
    await tester.pumpAndSettle();

    expect(find.text('Welcome back'), findsOneWidget);
    expect(find.text('Continue'), findsOneWidget);
  });

  testWidgets('bottom navigation opens the transactions tab', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(
          home: DashboardScreen(
            name: 'Amril',
            goal: 'Rumah',
            price: '100000000',
            duration: '12',
            income: '10000000',
            daily: '100000',
            autoAnalyzeWithAI: false,
            localDemo: true,
          ),
        ),
      ),
    );

    expect(find.byType(BottomNavigationBar), findsNothing);
    await tester.tap(find.text('Transactions'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Track and manage your finances'), findsOneWidget);
    expect(find.text('Transactions'), findsNWidgets(2));

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('add transaction form offers camera and local image choices', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(
          home: DashboardScreen(
            name: 'Amril',
            goal: 'Rumah',
            price: '100000000',
            duration: '12',
            income: '10000000',
            daily: '100000',
            autoAnalyzeWithAI: false,
            localDemo: true,
          ),
        ),
      ),
    );

    await tester.tap(find.text('Transactions'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.byTooltip('Add Transaction'));
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('Ambil foto'), findsOneWidget);
    expect(find.text('Pilih file'), findsOneWidget);
    expect(
      find.textContaining('Scan struk atau pilih gambar.'),
      findsOneWidget,
    );
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 1));
  });
}
