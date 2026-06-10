import 'persona.dart';

/// Builds the natural-language message sent to Gemini for a persona.
/// The genui system prompt already tells the model to answer in A2UI; here we
/// only provide the task + data + presentation rules.
String buildDemoMessage(Persona persona, String agendaJson) {
  final interests = persona.interests.isEmpty
      ? '(ninguno — vino por casualidad, sin experiencia técnica)'
      : persona.interests.join(', ');

  final edgeCaseRule = persona.interests.isEmpty
      ? 'Este asistente NO tiene intereses técnicos. No abrumes a este asistente '
          'con charlas avanzadas: recomiéndale lo más accesible y social '
          '(bienvenida, soft skills, networking, almuerzo, cierre) con un tono '
          'cálido y humano, e invítalo amablemente a probar UNA charla introductoria.'
      : 'Prioriza las sesiones que encajan con sus intereses; puedes incluir '
          '1-2 sesiones cercanas aunque no sean exactas si le aportan.';

  return '''
Eres el asistente del evento DevFest Ecuador 2025. Arma la AGENDA PERSONALIZADA
del día para este asistente.

Asistente: ${persona.name} — ${persona.role}.
Intereses: $interests.

Agenda completa del evento (JSON):
$agendaJson

Instrucciones:
- Empieza con un breve saludo personalizado (un Text corto) dirigido a ${persona.name}.
- Debajo, lista las sesiones recomendadas EN ORDEN DE HORARIO usando un componente
  SessionCard por sesión (con time, title, speaker, room, track).
- Marca recommended=true en las más relevantes y agrega un campo "reason" de una
  frase explicando por qué encaja.
- $edgeCaseRule
- No inventes sesiones que no estén en el JSON. Usa un Column como raíz.
''';
}
