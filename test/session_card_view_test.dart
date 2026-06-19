import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:genui_test/demo/agenda_validation.dart';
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

  testWidgets('flags an invented session that is not in the agenda',
      (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(
        body: SessionCardView(
          time: '10:00',
          title: 'Taller secreto de Rust',
          speaker: 'Nadie',
          room: 'Sala X',
          track: 'Rust',
          validation: CardValidation(existsInAgenda: false, mismatches: []),
        ),
      ),
    ));

    expect(find.textContaining('No está en la agenda'), findsOneWidget);
  });

  testWidgets('flags a session whose fields were altered by the model',
      (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(
        body: SessionCardView(
          time: '11:15',
          title: 'Despliega en minutos con Cloud Run',
          speaker: 'Sofía Lara',
          room: 'Sala Fantasma',
          track: 'Cloud',
          validation: CardValidation(
            existsInAgenda: true,
            mismatches: ["room: 'Sala Fantasma' ≠ 'M309'"],
          ),
        ),
      ),
    ));

    expect(find.textContaining('Datos alterados'), findsOneWidget);
    expect(find.textContaining('M309'), findsOneWidget);
  });

  testWidgets('a clean card shows no warning banner', (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(
        body: SessionCardView(
          time: '09:25',
          title: 'GenUI en Flutter',
          speaker: 'María Torres',
          room: 'Aula 101',
          track: 'Flutter',
          validation: CardValidation(existsInAgenda: true, mismatches: []),
        ),
      ),
    ));

    expect(find.textContaining('No está en la agenda'), findsNothing);
    expect(find.textContaining('Datos alterados'), findsNothing);
  });
}
