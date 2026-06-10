import 'package:flutter_test/flutter_test.dart';
import 'package:genui_test/demo/session.dart';

void main() {
  const sampleJson = '''
  [
    {"id":"a","title":"Talk A","speaker":"Sp A","track":"Flutter","time":"09:25","room":"R1","level":"Intro","lang":"ES","illustrative":false},
    {"id":"b","title":"Talk B","speaker":"Sp B","track":"AI","time":"10:20","room":"R2","level":"Avanzado","lang":"EN","illustrative":true}
  ]
  ''';

  test('listFromJson parses all sessions and fields', () {
    final sessions = Session.listFromJson(sampleJson);
    expect(sessions, hasLength(2));
    expect(sessions.first.id, 'a');
    expect(sessions.first.title, 'Talk A');
    expect(sessions.first.track, 'Flutter');
    expect(sessions.first.time, '09:25');
    expect(sessions[1].illustrative, true);
  });
}
