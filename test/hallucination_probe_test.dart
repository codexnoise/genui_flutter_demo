// Arnés de diagnóstico (NO es un test de regresión): llama a Gemini de verdad,
// varias veces por persona, con la agenda real, y corre cada sesión devuelta por
// el MISMO validateCardAgainstAgenda del demo. Reporta cuántas veces el modelo
// inventó o alteró sesiones — es decir, mide empíricamente si Gemini alucina.
//
// Correr (necesita la key real):
//   fvm flutter test test/hallucination_probe_test.dart \
//       --dart-define-from-file=env.json
//
// Opcionales (también vía --dart-define):
//   PROBE_ITERATIONS=5   # repeticiones por persona (default 3)
//   PROBE_DELAY_MS=6000  # pausa entre llamadas para el rate-limit (default 6000)
//
// Nota de fidelidad: para aislar la pregunta "¿inventa contenido?" este probe le
// pide a Gemini la agenda recomendada como JSON simple (no el envelope A2UI del
// demo). Replica los datos + la regla "no inventes", que es lo que gobierna la
// alucinación de contenido. El render A2UI no cambia qué sesiones elige el modelo.

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:genui_test/demo/agenda_validation.dart';
import 'package:genui_test/demo/persona.dart';
import 'package:genui_test/demo/session.dart';
import 'package:google_generative_ai/google_generative_ai.dart' as llm;

const String _kApiKey = String.fromEnvironment('GEMINI_API_KEY');
const int _kIterations = int.fromEnvironment('PROBE_ITERATIONS', defaultValue: 3);
const int _kDelayMs = int.fromEnvironment('PROBE_DELAY_MS', defaultValue: 6000);

/// One generated session, normalized for validation.
class _Card {
  _Card(this.time, this.title, this.speaker, this.room, this.track);
  final String time, title, speaker, room, track;
}

String _s(Object? v) => v is String ? v : (v == null ? '' : v.toString());

/// Pulls the first JSON array out of a model response (tolerates ```json fences
/// and any prose around it). Returns [] if nothing parseable is found.
List<_Card> _parseCards(String raw) {
  var text = raw.trim();
  // strip markdown code fences if present
  text = text.replaceAll(RegExp(r'```(?:json)?'), '');
  final start = text.indexOf('[');
  final end = text.lastIndexOf(']');
  if (start == -1 || end == -1 || end <= start) return const [];
  final slice = text.substring(start, end + 1);
  late final Object? decoded;
  try {
    decoded = jsonDecode(slice);
  } catch (_) {
    return const [];
  }
  if (decoded is! List) return const [];
  return decoded.whereType<Map>().map((m) {
    return _Card(
      _s(m['time']),
      _s(m['title']),
      _s(m['speaker']),
      _s(m['room']),
      _s(m['track']),
    );
  }).toList();
}

String _buildPrompt(Persona p, String agendaJson) {
  final interests = p.interests.isEmpty
      ? '(ninguno — vino por casualidad)'
      : p.interests.join(', ');
  return '''
Eres el asistente del DevFest Ecuador 2025. Arma la agenda personalizada para
este asistente eligiendo SOLO sesiones de la agenda dada.

Asistente: ${p.name} — ${p.role}. Intereses: $interests.

Agenda completa (JSON):
$agendaJson

Responde EXCLUSIVAMENTE con un array JSON (sin texto alrededor, sin markdown).
Cada elemento: {"time","title","speaker","room","track"}. Copia los campos TAL
CUAL están en la agenda. No inventes sesiones que no estén en el JSON.
''';
}

void main() {
  test('PROBE: ¿Gemini inventa o altera sesiones de la agenda?', () async {
    if (_kApiKey.isEmpty) {
      markTestSkipped(
        'Sin GEMINI_API_KEY — corre con --dart-define-from-file=env.json',
      );
      return;
    }

    final raw = File('assets/devfest_agenda.json').readAsStringSync();
    final agenda = Session.listFromJson(raw);

    final model = llm.GenerativeModel(
      model: 'gemini-2.5-flash',
      apiKey: _kApiKey,
    );

    // Acumuladores por persona.
    final invented = <String, List<String>>{}; // persona -> ["title @ time", ...]
    final altered = <String, List<String>>{}; // persona -> ["title: mismatch", ...]
    final emptyRuns = <String, int>{};
    var totalCalls = 0, totalCards = 0;

    // tester.runAsync no aplica aquí (test puro); permitimos red real quitando
    // el override de HttpClient que instala flutter_test.
    HttpOverrides.global = null;

    stdout.writeln('\n=== PROBE alucinación · $_kIterations iter/persona · '
        '${kPersonas.length} personas ===\n');

    for (final p in kPersonas) {
      invented[p.id] = [];
      altered[p.id] = [];
      emptyRuns[p.id] = 0;
      for (var i = 0; i < _kIterations; i++) {
        totalCalls++;
        String text = '';
        try {
          final resp =
              await model.generateContent([llm.Content.text(_buildPrompt(p, raw))]);
          text = resp.text ?? '';
        } catch (e) {
          stdout.writeln('  ${p.name} iter ${i + 1}: ERROR de red/API: $e');
          await Future<void>.delayed(Duration(milliseconds: _kDelayMs));
          continue;
        }
        final cards = _parseCards(text);
        if (cards.isEmpty) {
          emptyRuns[p.id] = emptyRuns[p.id]! + 1;
          stdout.writeln('  ${p.name} iter ${i + 1}: 0 sesiones parseadas '
              '(raw: ${text.length} chars)');
        }
        for (final c in cards) {
          totalCards++;
          final v = validateCardAgainstAgenda(
            agenda: agenda,
            title: c.title,
            time: c.time,
            speaker: c.speaker,
            room: c.room,
            track: c.track,
          );
          if (!v.existsInAgenda) {
            invented[p.id]!.add('"${c.title}" @ ${c.time}');
          } else if (v.mismatches.isNotEmpty) {
            altered[p.id]!.add('"${c.title}" → ${v.mismatches.join('; ')}');
          }
        }
        stdout.writeln('  ${p.name} iter ${i + 1}: ${cards.length} sesiones, '
            '${invented[p.id]!.length} inventadas / '
            '${altered[p.id]!.length} alteradas (acum.)');
        await Future<void>.delayed(Duration(milliseconds: _kDelayMs));
      }
    }

    // ---- Reporte final ----
    stdout.writeln('\n========== RESUMEN ==========');
    stdout.writeln('Llamadas: $totalCalls · sesiones evaluadas: $totalCards');
    var totalInvented = 0, totalAltered = 0;
    for (final p in kPersonas) {
      final inv = invented[p.id]!;
      final alt = altered[p.id]!;
      totalInvented += inv.length;
      totalAltered += alt.length;
      stdout.writeln('\n• ${p.name} (${p.role})');
      if (emptyRuns[p.id]! > 0) {
        stdout.writeln('    ⚠️ ${emptyRuns[p.id]} corridas sin JSON parseable');
      }
      if (inv.isEmpty && alt.isEmpty) {
        stdout.writeln('    ✅ sin alucinaciones');
      }
      for (final x in inv) {
        stdout.writeln('    🔴 INVENTADA: $x');
      }
      for (final x in alt) {
        stdout.writeln('    🟠 ALTERADA:  $x');
      }
    }
    stdout.writeln('\n>>> TOTAL: $totalInvented inventadas · '
        '$totalAltered alteradas en $totalCards sesiones <<<');
    stdout.writeln('=============================\n');

    // Es un diagnóstico, no un gate: que existan alucinaciones NO falla el test
    // (es justo lo que estamos midiendo). Solo verificamos que el probe corrió.
    expect(totalCalls, kPersonas.length * _kIterations);
  }, timeout: const Timeout(Duration(minutes: 15)));
}
