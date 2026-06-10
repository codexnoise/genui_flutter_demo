import 'package:flutter_test/flutter_test.dart';
import 'package:genui_test/demo/persona.dart';

void main() {
  test('there are exactly 5 personas with unique ids', () {
    expect(kPersonas, hasLength(5));
    final ids = kPersonas.map((p) => p.id).toSet();
    expect(ids, hasLength(5));
  });

  test('Tío Beto has no interests (edge case persona)', () {
    final beto = kPersonas.firstWhere((p) => p.id == 'beto');
    expect(beto.interests, isEmpty);
  });

  test('Daniela is interested in Flutter', () {
    final dani = kPersonas.firstWhere((p) => p.id == 'daniela');
    expect(dani.interests, contains('Flutter'));
  });
}
