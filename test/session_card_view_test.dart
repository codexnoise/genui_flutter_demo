import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:genui_test/demo/session_card_view.dart';

void main() {
  testWidgets('renders title, speaker, time, room and track', (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(
        body: SessionCardView(
          time: '09:25',
          title: 'GenUI en Flutter',
          speaker: 'María Torres',
          room: 'Aula 101',
          track: 'Flutter',
          recommended: true,
          reason: 'Encaja con tu interés en Flutter',
        ),
      ),
    ));

    expect(find.text('GenUI en Flutter'), findsOneWidget);
    expect(find.text('María Torres'), findsOneWidget);
    expect(find.text('09:25'), findsOneWidget);
    expect(find.textContaining('Aula 101'), findsOneWidget);
    expect(find.text('Flutter'), findsOneWidget);
    expect(find.textContaining('Encaja'), findsOneWidget);
  });
}
