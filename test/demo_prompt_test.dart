import 'package:flutter_test/flutter_test.dart';
import 'package:genui_test/demo/demo_prompt.dart';
import 'package:genui_test/demo/persona.dart';

void main() {
  const agendaJson = '[{"id":"x","title":"T","track":"Flutter"}]';

  test('message includes persona name, role and the agenda json', () {
    const dani = Persona(
        id: 'd', name: 'Daniela', emoji: 'x', role: 'Mobile dev',
        interests: ['Flutter']);
    final msg = buildDemoMessage(dani, agendaJson);
    expect(msg, contains('Daniela'));
    expect(msg, contains('Mobile dev'));
    expect(msg, contains('Flutter'));
    expect(msg, contains(agendaJson));
    expect(msg, contains('SessionCard'));
  });

  test('no-interest persona triggers the warm/accessible instruction', () {
    const beto = Persona(
        id: 'b', name: 'Tío Beto', emoji: 'x', role: 'Vino por casualidad',
        interests: []);
    final msg = buildDemoMessage(beto, agendaJson);
    expect(msg.toLowerCase(), contains('no abrum'));
  });
}
