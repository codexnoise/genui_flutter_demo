import 'package:flutter_test/flutter_test.dart';
import 'package:genui_test/demo/agenda_validation.dart';
import 'package:genui_test/demo/session.dart';

Session _s({
  required String id,
  required String title,
  required String speaker,
  required String track,
  required String time,
  required String room,
}) =>
    Session(
      id: id,
      title: title,
      speaker: speaker,
      track: track,
      time: time,
      room: room,
      level: 'Intro',
      lang: 'ES',
      illustrative: true,
    );

void main() {
  final agenda = [
    _s(
      id: 'flutter-genui',
      title: 'GenUI en Flutter: que la IA construya tu interfaz',
      speaker: 'María Torres',
      track: 'Flutter',
      time: '09:25',
      room: 'Aula 101',
    ),
    _s(
      id: 'cloud-run',
      title: 'Despliega en minutos con Cloud Run',
      speaker: 'Sofía Lara',
      track: 'Cloud',
      time: '11:15',
      room: 'M309',
    ),
  ];

  test('a card matching a real session exactly is clean', () {
    final r = validateCardAgainstAgenda(
      agenda: agenda,
      title: 'GenUI en Flutter: que la IA construya tu interfaz',
      time: '09:25',
      speaker: 'María Torres',
      room: 'Aula 101',
      track: 'Flutter',
    );
    expect(r.existsInAgenda, isTrue);
    expect(r.mismatches, isEmpty);
    expect(r.isClean, isTrue);
  });

  test('a card whose title is not in the agenda is flagged as invented', () {
    final r = validateCardAgainstAgenda(
      agenda: agenda,
      title: 'Taller secreto de Rust',
      time: '10:00',
      speaker: 'Nadie',
      room: 'Sala X',
      track: 'Rust',
    );
    expect(r.existsInAgenda, isFalse);
    expect(r.isClean, isFalse);
  });

  test('a card matching by title but with a wrong room reports the mismatch', () {
    final r = validateCardAgainstAgenda(
      agenda: agenda,
      title: 'Despliega en minutos con Cloud Run',
      time: '11:15',
      speaker: 'Sofía Lara',
      room: 'Sala Fantasma',
      track: 'Cloud',
    );
    expect(r.existsInAgenda, isTrue);
    expect(r.isClean, isFalse);
    // The deviation message should point at the real value.
    expect(r.mismatches.join(' '), contains('M309'));
  });

  test('title match tolerates case and surrounding whitespace', () {
    final r = validateCardAgainstAgenda(
      agenda: agenda,
      title: '  genui EN flutter: que la ia construya tu interfaz ',
      time: '09:25',
      speaker: 'María Torres',
      room: 'Aula 101',
      track: 'Flutter',
    );
    expect(r.existsInAgenda, isTrue);
    expect(r.isClean, isTrue);
  });

  test('an omitted optional field is not counted as a deviation', () {
    final r = validateCardAgainstAgenda(
      agenda: agenda,
      title: 'Despliega en minutos con Cloud Run',
      time: '11:15',
      speaker: '', // model simply didn't send a speaker
      room: 'M309',
      track: 'Cloud',
    );
    expect(r.existsInAgenda, isTrue);
    expect(r.isClean, isTrue);
  });
}
