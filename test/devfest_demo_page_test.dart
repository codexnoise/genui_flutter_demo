import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:genui_test/demo/devfest_demo_page.dart';
import 'package:genui_test/demo/session_card_view.dart';

void main() {
  testWidgets('tapping a persona with no API key shows the deterministic fallback agenda',
      (tester) async {
    await tester.pumpWidget(const MaterialApp(home: DevFestDemoPage()));
    // Deja que cargue la agenda (asset) en initState.
    await tester.pumpAndSettle();

    // Toca a Daniela (intereses Flutter/Android/Mobile).
    await tester.tap(find.text('Daniela').first);
    await tester.pumpAndSettle();

    // Sin API key → plan B determinista → al menos una SessionCardView.
    expect(find.byType(SessionCardView), findsWidgets);
  });
}
