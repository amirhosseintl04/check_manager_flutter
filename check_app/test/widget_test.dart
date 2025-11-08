// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:check_app/main.dart';

void main() {
  testWidgets('Counter increments smoke test', (WidgetTester tester) async {
    // Build a minimal MaterialApp with the page under test to avoid app-level
    // locale configuration from `CheckApp` interfering with the test.
    await tester.pumpWidget(const MaterialApp(home: CheckListPage()));

    // Verify that the main app bar title is present (smoke test for our page).
    expect(find.text('مدیریت چک‌های من'), findsOneWidget);
  });
}
