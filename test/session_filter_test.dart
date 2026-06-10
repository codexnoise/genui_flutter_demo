import 'package:flutter_test/flutter_test.dart';
import 'package:genui_test/demo/session.dart';
import 'package:genui_test/demo/persona.dart';

void main() {
  final agenda = Session.listFromJson('''
  [
    {"id":"f","title":"Flutter talk","speaker":"x","track":"Flutter","time":"09:25","room":"R","level":"Intro","lang":"ES","illustrative":true},
    {"id":"ai","title":"AI talk","speaker":"x","track":"Cloud/AI","time":"10:20","room":"R","level":"Avanzado","lang":"ES","illustrative":true},
    {"id":"lunch","title":"Almuerzo","speaker":"x","track":"General","time":"13:25","room":"R","level":"Intro","lang":"ES","illustrative":true},
    {"id":"soft","title":"Soft skills","speaker":"x","track":"Soft Skills","time":"11:15","room":"R","level":"Intro","lang":"ES","illustrative":true}
  ]
  ''');

  test('persona with interests gets track-matching sessions, sorted by time', () {
    const dani = Persona(
        id: 'd', name: 'D', emoji: 'x', role: 'r', interests: ['Flutter']);
    final result = sessionsForPersona(dani, agenda);
    expect(result.map((s) => s.id), ['f']);
  });

  test('AI interest matches composite track "Cloud/AI"', () {
    const m = Persona(
        id: 'm', name: 'M', emoji: 'x', role: 'r', interests: ['AI']);
    final result = sessionsForPersona(m, agenda);
    expect(result.map((s) => s.id), contains('ai'));
  });

  test('persona with no interests gets accessible/social sessions', () {
    const beto =
        Persona(id: 'b', name: 'B', emoji: 'x', role: 'r', interests: []);
    final result = sessionsForPersona(beto, agenda);
    final ids = result.map((s) => s.id).toSet();
    expect(ids, containsAll(['lunch', 'soft']));
    expect(ids, isNot(contains('ai'))); // not an advanced technical talk
  });
}
