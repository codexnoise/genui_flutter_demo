// Tests del launcher: muestra las dos opciones y navega a cada demo.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:genui_test/home_launcher_page.dart';
import 'package:genui_test/main.dart';
import 'package:genui_test/demo/devfest_demo_page.dart';

void main() {
  testWidgets('muestra las dos opciones de demo', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: HomeLauncherPage()));

    expect(find.text('Chat libre'), findsOneWidget);
    expect(find.text('DevFest demo'), findsOneWidget);
  });

  testWidgets('navega al DevFest demo al tocar su tarjeta', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: HomeLauncherPage()));

    await tester.tap(find.text('DevFest demo'));
    await tester.pumpAndSettle();

    // La pantalla del DevFest renderiza los chips de persona.
    expect(find.byType(DevFestDemoPage), findsOneWidget);
    expect(find.text('Daniela'), findsOneWidget);
  });

  testWidgets('navega al chat libre al tocar su tarjeta', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: HomeLauncherPage()));

    await tester.tap(find.text('Chat libre'));
    await tester.pumpAndSettle();

    expect(find.byType(GenUiHomePage), findsOneWidget);
  });
}
