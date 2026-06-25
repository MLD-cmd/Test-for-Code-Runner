// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:maestrai_poc/main.dart';

void main() {
  testWidgets('MaestrAI POC smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const MaestrAiPocApp());

    expect(find.text('MaestrAI POC'), findsWidgets);
    expect(find.text('Backend'), findsOneWidget);
    expect(find.text('Handwritten Submission'), findsOneWidget);
    expect(find.byIcon(Icons.photo_camera_outlined), findsOneWidget);
  });
}
