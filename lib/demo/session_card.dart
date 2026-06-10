// CatalogItem personalizado: una tarjeta de sesión del DevFest. Mismo patrón
// que lib/product_card.dart. Gemini la "ordena" emitiendo
//   {"component": "SessionCard", "time": "...", "title": "...", ...}
// y este widgetBuilder la renderiza con SessionCardView.

import 'package:genui/genui.dart';
import 'package:json_schema_builder/json_schema_builder.dart';

import 'session_card_view.dart';

final _schema = S.object(
  description:
      'Una tarjeta de sesión/charla del DevFest. Úsala para cada sesión '
      'recomendada al asistente. Ponlas en orden de horario dentro de un Column.',
  properties: {
    'time': S.string(description: 'Hora de inicio, ej. "09:25".'),
    'title': S.string(description: 'Título de la sesión.'),
    'speaker': S.string(description: 'Nombre del speaker.'),
    'room': S.string(description: 'Salón o sala, ej. "Aula 101".'),
    'track': S.string(description: 'Track/tema, ej. "Flutter", "AI", "Web".'),
    'recommended': S.boolean(
      description: 'true si es especialmente recomendada para este asistente.',
    ),
    'reason': S.string(
      description:
          'Una frase corta explicando por qué encaja con el asistente. Opcional.',
    ),
  },
  required: ['time', 'title', 'track'],
);

String? _str(Object? v) {
  if (v is String) return v;
  if (v is Map && v['literalString'] is String) {
    return v['literalString'] as String;
  }
  return null;
}

final sessionCard = CatalogItem(
  name: 'SessionCard',
  dataSchema: _schema,
  widgetBuilder: (itemContext) {
    final data = itemContext.data as JsonMap;
    return SessionCardView(
      time: _str(data['time']) ?? '',
      title: _str(data['title']) ?? 'Sesión',
      speaker: _str(data['speaker']) ?? '',
      room: _str(data['room']) ?? '',
      track: _str(data['track']) ?? '',
      recommended: data['recommended'] == true,
      reason: _str(data['reason']),
    );
  },
  exampleData: [
    () => '''
      [
        {
          "id": "root",
          "component": "Column",
          "children": ["s1", "s2"]
        },
        {
          "id": "s1",
          "component": "SessionCard",
          "time": "09:25",
          "title": "GenUI en Flutter: que la IA construya tu interfaz",
          "speaker": "María Torres",
          "room": "Aula 101",
          "track": "Flutter",
          "recommended": true,
          "reason": "Encaja con tu interés en Flutter"
        },
        {
          "id": "s2",
          "component": "SessionCard",
          "time": "10:20",
          "title": "Optimización de rendimiento en Flutter",
          "speaker": "Diego Andrade",
          "room": "Aula 101",
          "track": "Flutter",
          "recommended": false
        }
      ]
    ''',
  ],
);
