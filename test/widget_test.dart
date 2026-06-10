// Smoke test básico de la demo GenUI.

import 'package:flutter_test/flutter_test.dart';

import 'package:genui_test/main.dart';

void main() {
  testWidgets('La app arranca y muestra el input', (WidgetTester tester) async {
    await tester.pumpWidget(const GenUiDemoApp());

    expect(find.text('Enviar'), findsOneWidget);
  });
}
