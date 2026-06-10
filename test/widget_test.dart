// Smoke test for DevFestDemoPage — verifies the persona chips are rendered.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:genui_test/demo/devfest_demo_page.dart';

void main() {
  testWidgets('DevFestDemoPage muestra el chip de Daniela',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: DevFestDemoPage()),
    );

    // The persona chips are built synchronously; no asset/network needed.
    expect(find.text('Daniela'), findsOneWidget);
  });
}
