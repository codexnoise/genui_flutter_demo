# DevFest GenUI Demo — Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Build a ready-to-run GenUI demo where tapping one of 5 attendee personas makes Gemini generate a personalized DevFest Ecuador 2025 agenda — no text input — with a guaranteed live+fallback path for stage use.

**Architecture:** A plain Flutter shell (`DevFestDemoPage`, the new home) shows a row of 5 persona chips and a GenUI `Surface`. Tapping a persona sends that persona's profile + the full agenda JSON to Gemini through the existing pipeline (`Conversation` + `A2uiTransportAdapter` + `SurfaceController`), which renders the answer using a new `SessionCard` catalog item. On any live failure the page falls back first to a captured A2UI replay (`assets/fallback/<id>.json`), and if that is missing, to a deterministic Dart rendering built directly from the agenda — so it never fails on stage.

**Tech Stack:** Flutter 3.44.1 (fvm), `genui ^0.9.2`, `google_generative_ai ^0.4.7` (Gemini `gemini-2.5-flash`), `json_schema_builder ^0.1.3`.

---

## Notes for the implementer

- Run all Flutter commands with `fvm` (e.g. `fvm flutter test`, `fvm flutter analyze`).
- Run the app with the API key: `fvm flutter run -d <device> --dart-define-from-file=env.json`.
- **Git:** this project is currently NOT a git repo. If you want the commit steps to work, run `git init` once first (Task 0). Otherwise skip every "Commit" step — they are optional and never block functionality.
- Follow the existing `CatalogItem` pattern already implemented in `lib/product_card.dart`. `SessionCard` mirrors it.
- The GenUI pipeline pattern to mirror lives in `lib/main.dart` (`_GenUiHomePageState`): `SurfaceController(catalogs: [catalog])`, `A2uiTransportAdapter(onSend:)`, `Conversation(controller:, transport:)`, `conversation.events.listen(...)` with `ConversationSurfaceAdded/Removed` (`event.surfaceId`), `controller.contextFor(id)`, `Surface(surfaceContext: ...)`, `PromptBuilder.chat(catalog: catalog).systemPromptJoined()`.

## File Structure

| File | Responsibility |
|------|----------------|
| `assets/devfest_agenda.json` | Agenda data: 6 real + ~16 illustrative sessions/service items |
| `lib/demo/session.dart` | `Session` model, `Session.listFromJson`, `loadAgenda`, `sessionsForPersona` filter |
| `lib/demo/persona.dart` | `Persona` model + `kPersonas` (the 5 personas) |
| `lib/demo/session_card_view.dart` | Plain Flutter `SessionCardView` widget (the visual) |
| `lib/demo/session_card.dart` | `sessionCard` `CatalogItem` (wraps `SessionCardView`) |
| `lib/demo/demo_prompt.dart` | `buildDemoMessage(persona, agendaJson)` → prompt string |
| `lib/demo/devfest_demo_page.dart` | The demo page: pipeline + persona row + Surface + fallback chain |
| `assets/fallback/*.json` | Captured A2UI per persona (populated in Task 8; optional) |
| `lib/main.dart` | Set `home: DevFestDemoPage`; keep old chat page reachable |
| `pubspec.yaml` | Register `assets/` |
| `test/*` | Deterministic tests |

---

## Task 0: (Optional) Initialize git for commits

**Files:** none (repo metadata only)

- [ ] **Step 1: Initialize git so commit steps work**

Run:
```bash
cd /Users/giftpoint/Documents/projects/genui_test
git init && git add -A && git commit -m "chore: baseline before DevFest demo"
```
Expected: a baseline commit is created. If you skip this task, ignore all later "Commit" steps.

---

## Task 1: Agenda data + `Session` model + parsing

**Files:**
- Create: `assets/devfest_agenda.json`
- Create: `lib/demo/session.dart`
- Test: `test/session_test.dart`

- [ ] **Step 1: Create the agenda asset**

Create `assets/devfest_agenda.json` with this exact content:

```json
[
  { "id": "opening", "title": "Opening / Bienvenida", "speaker": "GDG Ecuador", "track": "General", "time": "09:00", "room": "Auditorio", "level": "Intro", "lang": "ES", "illustrative": true },
  { "id": "agentes-js", "title": "Creando Agentes IA en el navegador usando JavaScript", "speaker": "Erick Wendel", "track": "AI/Web", "time": "09:25", "room": "Salón Azul", "level": "Intermedio", "lang": "ES", "illustrative": false },
  { "id": "flutter-genui", "title": "GenUI en Flutter: que la IA construya tu interfaz", "speaker": "María Torres", "track": "Flutter", "time": "09:25", "room": "Aula 101", "level": "Intermedio", "lang": "ES", "illustrative": true },
  { "id": "web-perf", "title": "Core Web Vitals: webs que vuelan", "speaker": "Ana Reyes", "track": "Web", "time": "09:25", "room": "Sala Verde", "level": "Intro", "lang": "ES", "illustrative": true },
  { "id": "compiler-review", "title": "¿El compilador puede hacer code review por ti?", "speaker": "Frank Moreno", "track": "Software Architecture", "time": "10:20", "room": "Casa Blanca", "level": "Avanzado", "lang": "ES", "illustrative": false },
  { "id": "flutter-perf", "title": "Optimización de rendimiento en Flutter", "speaker": "Diego Andrade", "track": "Flutter", "time": "10:20", "room": "Aula 101", "level": "Avanzado", "lang": "ES", "illustrative": true },
  { "id": "web-wasm", "title": "WebAssembly para frontend devs", "speaker": "Luis Ponce", "track": "Web", "time": "10:20", "room": "Sala Verde", "level": "Avanzado", "lang": "ES", "illustrative": true },
  { "id": "remote-work", "title": "Remote Work and Job Best Practices", "speaker": "Jairo Suárez", "track": "Soft Skills", "time": "11:15", "room": "D128", "level": "Intro", "lang": "ES", "illustrative": false },
  { "id": "android-jetpack", "title": "Jetpack Compose: UI moderna en Android", "speaker": "Carla Mendoza", "track": "Android", "time": "11:15", "room": "Aula 102", "level": "Intermedio", "lang": "ES", "illustrative": true },
  { "id": "cloud-run", "title": "Despliega en minutos con Cloud Run", "speaker": "Sofía Lara", "track": "Cloud", "time": "11:15", "room": "M309", "level": "Intro", "lang": "ES", "illustrative": true },
  { "id": "women-tech", "title": "Construyendo comunidad: mujeres en tech", "speaker": "Paola Vinueza", "track": "Soft Skills", "time": "11:15", "room": "Auditorio", "level": "Intro", "lang": "ES", "illustrative": true },
  { "id": "adk-k8s", "title": "Google ADK en Kubernetes: Acelera tus Agentes IA", "speaker": "Cami Martins", "track": "Cloud/AI", "time": "12:10", "room": "M309", "level": "Avanzado", "lang": "ES", "illustrative": false },
  { "id": "android-ml", "title": "ML on-device con Gemini Nano en Android", "speaker": "Pedro Vaca", "track": "Android/AI", "time": "12:10", "room": "Aula 102", "level": "Avanzado", "lang": "ES", "illustrative": true },
  { "id": "data-bigquery", "title": "Analítica a escala con BigQuery", "speaker": "Nadia Salas", "track": "Data", "time": "12:10", "room": "M201", "level": "Intermedio", "lang": "ES", "illustrative": true },
  { "id": "networking", "title": "Networking & Café", "speaker": "GDG Ecuador", "track": "General", "time": "12:55", "room": "Hall", "level": "Intro", "lang": "ES", "illustrative": true },
  { "id": "lunch", "title": "Almuerzo", "speaker": "GDG Ecuador", "track": "General", "time": "13:25", "room": "Comedor", "level": "Intro", "lang": "ES", "illustrative": true },
  { "id": "backend-security", "title": "Seguridad en el backend: lo que los devs olvidan", "speaker": "Laura Sanabria", "track": "Web/Security", "time": "14:25", "room": "M202", "level": "Intermedio", "lang": "ES", "illustrative": false },
  { "id": "firebase-ai", "title": "Firebase + Gemini: apps inteligentes sin backend", "speaker": "Javier Cox", "track": "Cloud/AI", "time": "14:25", "room": "M309", "level": "Intermedio", "lang": "ES", "illustrative": true },
  { "id": "data-vertex", "title": "Pipelines de ML con Vertex AI", "speaker": "Óscar Ruiz", "track": "Data/AI", "time": "14:25", "room": "M201", "level": "Avanzado", "lang": "ES", "illustrative": true },
  { "id": "gemini-cli", "title": "Gemini CLI: AI in Your Dev Loop", "speaker": "Adrian Catalan", "track": "AI", "time": "15:20", "room": "M302", "level": "Intermedio", "lang": "EN", "illustrative": false },
  { "id": "ux-design", "title": "Diseño UX para developers", "speaker": "Valeria Núñez", "track": "Design", "time": "15:20", "room": "D128", "level": "Intro", "lang": "ES", "illustrative": true },
  { "id": "closing", "title": "Closing & Sorteos", "speaker": "GDG Ecuador", "track": "General", "time": "16:05", "room": "Auditorio", "level": "Intro", "lang": "ES", "illustrative": true }
]
```

- [ ] **Step 2: Write the failing test**

Create `test/session_test.dart`:

```dart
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
```

- [ ] **Step 3: Run test to verify it fails**

Run: `fvm flutter test test/session_test.dart`
Expected: FAIL — `Target of URI doesn't exist: 'package:genui_test/demo/session.dart'`.

- [ ] **Step 4: Write minimal implementation**

Create `lib/demo/session.dart`:

```dart
import 'dart:convert';
import 'package:flutter/services.dart' show AssetBundle, rootBundle;

/// One agenda entry (a talk or a service item like lunch/networking).
class Session {
  const Session({
    required this.id,
    required this.title,
    required this.speaker,
    required this.track,
    required this.time,
    required this.room,
    required this.level,
    required this.lang,
    required this.illustrative,
  });

  final String id;
  final String title;
  final String speaker;
  final String track;
  final String time;
  final String room;
  final String level;
  final String lang;
  final bool illustrative;

  factory Session.fromMap(Map<String, Object?> m) => Session(
        id: m['id'] as String,
        title: m['title'] as String,
        speaker: m['speaker'] as String,
        track: m['track'] as String,
        time: m['time'] as String,
        room: m['room'] as String,
        level: m['level'] as String,
        lang: m['lang'] as String,
        illustrative: (m['illustrative'] as bool?) ?? false,
      );

  /// Parses a JSON array string into a list of sessions. Pure + testable.
  static List<Session> listFromJson(String jsonStr) {
    final list = jsonDecode(jsonStr) as List<Object?>;
    return list
        .map((e) => Session.fromMap(e as Map<String, Object?>))
        .toList();
  }
}

/// Loads the bundled agenda asset. Defaults to [rootBundle].
Future<List<Session>> loadAgenda([AssetBundle? bundle]) async {
  final b = bundle ?? rootBundle;
  final raw = await b.loadString('assets/devfest_agenda.json');
  return Session.listFromJson(raw);
}
```

- [ ] **Step 5: Run test to verify it passes**

Run: `fvm flutter test test/session_test.dart`
Expected: PASS (1 test).

- [ ] **Step 6: Commit**

```bash
git add assets/devfest_agenda.json lib/demo/session.dart test/session_test.dart
git commit -m "feat: agenda data and Session model"
```

---

## Task 2: `Persona` model + the 5 personas

**Files:**
- Create: `lib/demo/persona.dart`
- Test: `test/persona_test.dart`

- [ ] **Step 1: Write the failing test**

Create `test/persona_test.dart`:

```dart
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
```

- [ ] **Step 2: Run test to verify it fails**

Run: `fvm flutter test test/persona_test.dart`
Expected: FAIL — URI for `persona.dart` doesn't exist.

- [ ] **Step 3: Write minimal implementation**

Create `lib/demo/persona.dart`:

```dart
/// A demo attendee profile. Tapping it drives the personalized generation.
class Persona {
  const Persona({
    required this.id,
    required this.name,
    required this.emoji,
    required this.role,
    required this.interests,
  });

  final String id;
  final String name;
  final String emoji;
  final String role;
  final List<String> interests;
}

/// The 5 fixed demo personas. Order matters for the on-stage flow:
/// the four technical ones first, then the "came by accident" edge case.
const List<Persona> kPersonas = [
  Persona(
    id: 'daniela',
    name: 'Daniela',
    emoji: '👩‍💻',
    role: 'Mobile dev',
    interests: ['Flutter', 'Android', 'Mobile'],
  ),
  Persona(
    id: 'mateo',
    name: 'Mateo',
    emoji: '🤖',
    role: 'AI/ML Engineer',
    interests: ['AI', 'ML', 'Cloud'],
  ),
  Persona(
    id: 'valeria',
    name: 'Valeria',
    emoji: '🛡️',
    role: 'Backend / Security',
    interests: ['Cloud', 'Security', 'Architecture'],
  ),
  Persona(
    id: 'carlos',
    name: 'Carlos',
    emoji: '🎨',
    role: 'Frontend / Web',
    interests: ['Web', 'JavaScript', 'UX'],
  ),
  Persona(
    id: 'beto',
    name: 'Tío Beto',
    emoji: '🤷',
    role: 'Vino por casualidad',
    interests: [],
  ),
];
```

- [ ] **Step 4: Run test to verify it passes**

Run: `fvm flutter test test/persona_test.dart`
Expected: PASS (3 tests).

- [ ] **Step 5: Commit**

```bash
git add lib/demo/persona.dart test/persona_test.dart
git commit -m "feat: Persona model and the 5 demo personas"
```

---

## Task 3: `sessionsForPersona` deterministic filter

This filter powers the guaranteed Dart fallback (Task 7) and is independently testable.

**Files:**
- Modify: `lib/demo/session.dart` (append a top-level function)
- Test: `test/session_filter_test.dart`

- [ ] **Step 1: Write the failing test**

Create `test/session_filter_test.dart`:

```dart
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
```

- [ ] **Step 2: Run test to verify it fails**

Run: `fvm flutter test test/session_filter_test.dart`
Expected: FAIL — `sessionsForPersona` is not defined.

- [ ] **Step 3: Write minimal implementation**

Append to `lib/demo/session.dart` (add the import of persona at the top, and the function at the bottom):

At the top of the file, add to the imports:

```dart
import 'persona.dart';
```

At the bottom of the file, add:

```dart
/// Picks the sessions to show for a persona, sorted by start time.
///
/// - If the persona has interests, keep sessions whose `track` contains any
///   interest (case-insensitive). "AI" matches "Cloud/AI", etc.
/// - If the persona has NO interests (the "came by accident" case), keep the
///   accessible/social items: General service items, Soft Skills, and any
///   Intro-level session — never the advanced technical talks.
List<Session> sessionsForPersona(Persona p, List<Session> all) {
  bool keep(Session s) {
    if (p.interests.isEmpty) {
      return s.track == 'General' ||
          s.track.toLowerCase().contains('soft skills') ||
          (s.level == 'Intro' && s.track != 'General');
    }
    final track = s.track.toLowerCase();
    return p.interests.any((i) => track.contains(i.toLowerCase()));
  }

  final result = all.where(keep).toList()
    ..sort((a, b) => a.time.compareTo(b.time));
  return result;
}
```

- [ ] **Step 4: Run test to verify it passes**

Run: `fvm flutter test test/session_filter_test.dart`
Expected: PASS (3 tests).

- [ ] **Step 5: Commit**

```bash
git add lib/demo/session.dart test/session_filter_test.dart
git commit -m "feat: sessionsForPersona deterministic filter"
```

---

## Task 4: `SessionCardView` plain widget

The reusable visual, used both by the catalog item (Task 5) and the Dart fallback (Task 7).

**Files:**
- Create: `lib/demo/session_card_view.dart`
- Test: `test/session_card_view_test.dart`

- [ ] **Step 1: Write the failing test**

Create `test/session_card_view_test.dart`:

```dart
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
```

- [ ] **Step 2: Run test to verify it fails**

Run: `fvm flutter test test/session_card_view_test.dart`
Expected: FAIL — URI for `session_card_view.dart` doesn't exist.

- [ ] **Step 3: Write minimal implementation**

Create `lib/demo/session_card_view.dart`:

```dart
import 'package:flutter/material.dart';

/// Pure visual for one agenda session. No GenUI dependency, so it can be used
/// both by the SessionCard catalog item and by the deterministic fallback.
class SessionCardView extends StatelessWidget {
  const SessionCardView({
    super.key,
    required this.time,
    required this.title,
    required this.speaker,
    required this.room,
    required this.track,
    this.recommended = false,
    this.reason,
  });

  final String time;
  final String title;
  final String speaker;
  final String room;
  final String track;
  final bool recommended;
  final String? reason;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      elevation: recommended ? 3 : 1,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: recommended
            ? BorderSide(color: theme.colorScheme.primary, width: 1.5)
            : BorderSide.none,
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Time column
            SizedBox(
              width: 56,
              child: Text(
                time,
                style: theme.textTheme.titleMedium
                    ?.copyWith(fontWeight: FontWeight.bold),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      if (recommended) ...[
                        const Text('⭐ '),
                      ],
                      Expanded(
                        child: Text(
                          title,
                          style: theme.textTheme.titleMedium
                              ?.copyWith(fontWeight: FontWeight.w600),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '$speaker · $room',
                    style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 8,
                    runSpacing: 4,
                    children: [
                      Chip(
                        label: Text(track),
                        visualDensity: VisualDensity.compact,
                        materialTapTargetSize:
                            MaterialTapTargetSize.shrinkWrap,
                      ),
                    ],
                  ),
                  if (reason != null && reason!.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(
                      reason!,
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontStyle: FontStyle.italic,
                        color: theme.colorScheme.primary,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
```

- [ ] **Step 4: Run test to verify it passes**

Run: `fvm flutter test test/session_card_view_test.dart`
Expected: PASS (1 test).

- [ ] **Step 5: Commit**

```bash
git add lib/demo/session_card_view.dart test/session_card_view_test.dart
git commit -m "feat: SessionCardView visual widget"
```

---

## Task 5: `sessionCard` catalog item

Mirrors `lib/product_card.dart`. Wraps `SessionCardView` so Gemini can emit it.

**Files:**
- Create: `lib/demo/session_card.dart`

- [ ] **Step 1: Create the catalog item**

Create `lib/demo/session_card.dart`:

```dart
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
```

- [ ] **Step 2: Verify it compiles**

Run: `fvm flutter analyze lib/demo/session_card.dart`
Expected: "No issues found!"

- [ ] **Step 3: Commit**

```bash
git add lib/demo/session_card.dart
git commit -m "feat: SessionCard catalog item"
```

---

## Task 6: `buildDemoMessage` prompt builder

**Files:**
- Create: `lib/demo/demo_prompt.dart`
- Test: `test/demo_prompt_test.dart`

- [ ] **Step 1: Write the failing test**

Create `test/demo_prompt_test.dart`:

```dart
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
```

- [ ] **Step 2: Run test to verify it fails**

Run: `fvm flutter test test/demo_prompt_test.dart`
Expected: FAIL — URI for `demo_prompt.dart` doesn't exist.

- [ ] **Step 3: Write minimal implementation**

Create `lib/demo/demo_prompt.dart`:

```dart
import 'persona.dart';

/// Builds the natural-language message sent to Gemini for a persona.
/// The genui system prompt already tells the model to answer in A2UI; here we
/// only provide the task + data + presentation rules.
String buildDemoMessage(Persona persona, String agendaJson) {
  final interests = persona.interests.isEmpty
      ? '(ninguno — vino por casualidad, sin experiencia técnica)'
      : persona.interests.join(', ');

  final edgeCaseRule = persona.interests.isEmpty
      ? 'Este asistente NO tiene intereses técnicos. No lo abrumes con charlas '
          'avanzadas: recomiéndale lo más accesible y social (bienvenida, '
          'soft skills, networking, almuerzo, cierre) con un tono cálido y '
          'humano, e invítalo amablemente a probar UNA charla introductoria.'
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
```

- [ ] **Step 4: Run test to verify it passes**

Run: `fvm flutter test test/demo_prompt_test.dart`
Expected: PASS (2 tests).

- [ ] **Step 5: Commit**

```bash
git add lib/demo/demo_prompt.dart test/demo_prompt_test.dart
git commit -m "feat: demo prompt builder"
```

---

## Task 7: `DevFestDemoPage` (pipeline + persona row + Surface + fallback chain)

**Files:**
- Create: `lib/demo/devfest_demo_page.dart`
- Modify: `pubspec.yaml` (register assets)
- Modify: `lib/main.dart` (set new home, keep chat page reachable)

- [ ] **Step 1: Register assets in `pubspec.yaml`**

Replace the commented assets block (currently lines ~65-68) so the `flutter:` section includes:

```yaml
flutter:
  uses-material-design: true

  assets:
    - assets/devfest_agenda.json
    - assets/fallback/
```

Then create a placeholder so the `assets/fallback/` directory exists and bundles even when empty:

Create `assets/fallback/.gitkeep` with a single line:

```
placeholder
```

Run: `fvm flutter pub get`
Expected: "Got dependencies!"

- [ ] **Step 2: Create the demo page**

Create `lib/demo/devfest_demo_page.dart`:

```dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:genui/genui.dart';
import 'package:google_generative_ai/google_generative_ai.dart' as llm;

import '../product_card.dart';
import 'demo_prompt.dart';
import 'persona.dart';
import 'session.dart';
import 'session_card.dart';
import 'session_card_view.dart';

const String kGeminiApiKey = String.fromEnvironment('GEMINI_API_KEY');

/// Home del demo: fila de personas + Surface generada por Gemini, con plan B.
class DevFestDemoPage extends StatefulWidget {
  const DevFestDemoPage({super.key});

  @override
  State<DevFestDemoPage> createState() => _DevFestDemoPageState();
}

class _DevFestDemoPageState extends State<DevFestDemoPage> {
  late final SurfaceController _controller;
  late final A2uiTransportAdapter _transport;
  late final Conversation _conversation;
  late final llm.GenerativeModel _model;

  final _surfaceIds = <String>[];
  List<Session> _agenda = [];
  String _agendaJson = '';

  Persona? _active;
  bool _generating = false;
  // When set, render this deterministic fallback instead of the Surface.
  List<Session>? _fallback;
  String? _status;

  @override
  void initState() {
    super.initState();

    final catalog = BasicCatalogItems.asCatalog().copyWith(
      newItems: [productCard, sessionCard],
    );
    _controller = SurfaceController(catalogs: [catalog]);
    _transport = A2uiTransportAdapter(onSend: _onSendToLLM);
    _conversation = Conversation(controller: _controller, transport: _transport);

    _conversation.events.listen((event) {
      if (event is ConversationSurfaceAdded) {
        setState(() => _surfaceIds.add(event.surfaceId));
      } else if (event is ConversationSurfaceRemoved) {
        setState(() => _surfaceIds.remove(event.surfaceId));
      }
    });

    final systemPrompt =
        PromptBuilder.chat(catalog: catalog).systemPromptJoined();
    _model = llm.GenerativeModel(
      model: 'gemini-2.5-flash',
      apiKey: kGeminiApiKey,
      systemInstruction: llm.Content.system(systemPrompt),
    );

    _loadAgenda();
  }

  Future<void> _loadAgenda() async {
    final raw = await rootBundle.loadString('assets/devfest_agenda.json');
    setState(() {
      _agendaJson = raw;
      _agenda = Session.listFromJson(raw);
    });
  }

  // Cada tap manda un request FRESCO (sin historial acumulado entre personas).
  Future<void> _onSendToLLM(ChatMessage message) async {
    final buffer = StringBuffer();
    final stream = _model.generateContentStream([
      llm.Content.text(message.text),
    ]);
    await for (final response in stream) {
      final chunk = response.text;
      if (chunk != null && chunk.isNotEmpty) {
        buffer.write(chunk);
        _transport.addChunk(chunk);
      }
    }
    // CAPTURE: copia esta salida a assets/fallback/<persona>.json (ver Task 8).
    debugPrint('FALLBACK[${_active?.id}] >>>\n${buffer.toString()}\n<<< END');
  }

  Future<void> _selectPersona(Persona p) async {
    if (_generating) return;
    setState(() {
      _active = p;
      _surfaceIds.clear();
      _fallback = null;
      _generating = true;
      _status = '✨ Generando con Gemini…';
    });

    try {
      if (kGeminiApiKey.isEmpty) {
        throw StateError('Sin API key');
      }
      await _conversation.sendRequest(
        ChatMessage.user(buildDemoMessage(p, _agendaJson)),
      );
      setState(() => _status = null);
    } catch (e) {
      await _runFallback(p);
    } finally {
      if (mounted) setState(() => _generating = false);
    }
  }

  // Plan B: 1) replay de A2UI capturado si existe; 2) Dart determinista.
  Future<void> _runFallback(Persona p) async {
    final cached = await _loadCachedA2ui(p.id);
    if (cached != null && cached.trim().isNotEmpty) {
      _surfaceIds.clear();
      _transport.addChunk(cached);
      setState(() => _status = 'Modo offline (respuesta cacheada)');
      return;
    }
    setState(() {
      _fallback = sessionsForPersona(p, _agenda);
      _status = 'Modo offline';
    });
  }

  Future<String?> _loadCachedA2ui(String id) async {
    try {
      final s = await rootBundle.loadString('assets/fallback/$id.json');
      return s;
    } catch (_) {
      return null; // asset no existe → caemos al fallback determinista
    }
  }

  @override
  void dispose() {
    _conversation.dispose();
    _transport.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        backgroundColor: theme.colorScheme.inversePrimary,
        title: const Text('DevFest Ecuador 2025 — Agenda por IA'),
      ),
      body: Column(
        children: [
          // Fila de personas (sin input de texto).
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (final p in kPersonas)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: ChoiceChip(
                        selected: _active?.id == p.id,
                        onSelected: (_) => _selectPersona(p),
                        avatar: Text(p.emoji),
                        label: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(p.name,
                                style: const TextStyle(
                                    fontWeight: FontWeight.bold)),
                            Text(p.role,
                                style: theme.textTheme.bodySmall),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          if (_status != null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              child: Row(
                children: [
                  if (_generating)
                    const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  const SizedBox(width: 8),
                  Text(_status!, style: theme.textTheme.bodyMedium),
                ],
              ),
            ),
          const Divider(height: 1),
          Expanded(child: _buildBody()),
        ],
      ),
    );
  }

  Widget _buildBody() {
    if (_active == null) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            'Toca un asistente arriba.\nGemini le armará su agenda del DevFest '
            'en vivo. 👆',
            textAlign: TextAlign.center,
          ),
        ),
      );
    }

    // Plan B determinista (sin GenUI): lista de SessionCardView.
    if (_fallback != null) {
      final sessions = _fallback!;
      return ListView.builder(
        padding: const EdgeInsets.all(12),
        itemCount: sessions.length,
        itemBuilder: (context, i) {
          final s = sessions[i];
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: SessionCardView(
              time: s.time,
              title: s.title,
              speaker: s.speaker,
              room: s.room,
              track: s.track,
              recommended: true,
            ),
          );
        },
      );
    }

    // Camino normal: renderiza la última Surface generada por Gemini.
    if (_surfaceIds.isNotEmpty) {
      final id = _surfaceIds.last;
      return ListView(
        padding: const EdgeInsets.all(12),
        children: [Surface(surfaceContext: _controller.contextFor(id))],
      );
    }

    return const Center(child: CircularProgressIndicator());
  }
}
```

- [ ] **Step 3: Wire it as the home in `lib/main.dart`**

In `lib/main.dart`, add this import after the existing `product_card.dart` import:

```dart
import 'demo/devfest_demo_page.dart';
```

Then change the `home:` line inside `GenUiDemoApp.build` from:

```dart
      home: const GenUiHomePage(title: 'GenUI + Gemini (free)'),
```

to:

```dart
      home: const DevFestDemoPage(),
```

(Leave `GenUiHomePage` and its class in the file — it stays compilable and can be opened later if desired. No further change needed.)

- [ ] **Step 4: Analyze the whole project**

Run: `fvm flutter analyze`
Expected: "No issues found!"

- [ ] **Step 5: Run the full test suite**

Run: `fvm flutter test`
Expected: all tests PASS (session, persona, filter, session_card_view, demo_prompt). The pre-existing `test/widget_test.dart` may reference the old counter app — if it fails because the home changed, update or delete it (see note below).

> Note: `test/widget_test.dart` is the default Flutter counter test and likely already irrelevant to this app. If it fails, replace its body with a trivial smoke test or delete the file, then re-run `fvm flutter test`.

- [ ] **Step 6: Commit**

```bash
git add lib/demo/devfest_demo_page.dart lib/main.dart pubspec.yaml assets/fallback/.gitkeep
git commit -m "feat: DevFestDemoPage with live+fallback flow"
```

---

## Task 8: Capture run + populate fallbacks + manual stage verification

This produces the cached A2UI used as plan B layer 1, and verifies the whole demo end-to-end on a real device.

**Files:**
- Create: `assets/fallback/daniela.json`, `mateo.json`, `valeria.json`, `carlos.json`, `beto.json`

- [ ] **Step 1: Run the app with network + API key**

Run (pick your device, e.g. the Android emulator):
```bash
fvm flutter run -d emulator-5554 --dart-define-from-file=env.json
```
Expected: the DevFest demo home with 5 persona chips.

- [ ] **Step 2: Capture each persona's real A2UI**

For EACH of the 5 personas: tap the chip, wait for the agenda to render, then look at the run console for the line:

```
FALLBACK[<id>] >>>
<...raw A2UI text...>
<<< END
```

Copy the raw text between `>>>` and `<<< END` into `assets/fallback/<id>.json` (one file per persona id: `daniela`, `mateo`, `valeria`, `carlos`, `beto`).

- [ ] **Step 3: Verify the fallback path works offline**

Stop the app. Turn OFF the device/emulator network (airplane mode) OR temporarily run without the key:
```bash
fvm flutter run -d emulator-5554
```
(no `--dart-define-from-file`, so `kGeminiApiKey` is empty → forces the fallback path)

Tap each persona. Expected: each still renders an agenda — from the cached A2UI if you populated it in Step 2, otherwise from the deterministic Dart fallback (`SessionCardView` list). The "Modo offline" status shows. **Nothing crashes.**

- [ ] **Step 4: Final live check + commit**

Re-run with the key and network, tap through all 5 personas one more time. Confirm the "✨ Generando con Gemini…" badge shows during generation and Tío Beto gets a warm, accessible agenda.

```bash
git add assets/fallback/
git commit -m "chore: capture A2UI fallbacks for the 5 personas"
```

---

## Self-Review (done at authoring time)

**Spec coverage:**
- 5 personas (incl. no-interest "Tío Beto") → Task 2. ✅
- Agenda: 6 real + ~16 illustrative, `illustrative` flag → Task 1. ✅
- `SessionCard` catalog item → Task 5; visual → Task 4. ✅
- `DevFestDemoPage` new home, persona row, no text input → Task 7. ✅
- Prompt builder incl. edge-case warmth instruction → Task 6. ✅
- Live + fallback (cached A2UI replay → deterministic Dart) → Task 7 + Task 8. ✅
- Capture run → Task 8. ✅
- Deterministic tests (agenda parse, personas, filter, SessionCardView, prompt) → Tasks 1-6. ✅
- Reuse of existing pipeline + `ProductCard` kept in catalog → Task 7. ✅

**Note on a spec refinement:** the spec described the fallback as "cached A2UI per persona". The plan keeps that as the primary fallback layer (captured real output replayed via `addChunk`) and ADDS a deterministic Dart layer (`sessionsForPersona` + `SessionCardView`) as the final safety net, because hand-authoring the exact A2UI wire format is error-prone and the deterministic layer guarantees "never fails on stage" without depending on the parser. This strengthens the approved goal rather than changing it.

**Type consistency:** `Session`, `Persona`, `sessionsForPersona`, `buildDemoMessage`, `SessionCardView`, `sessionCard`, `DevFestDemoPage` names are used identically across tasks. `kGeminiApiKey` mirrors `lib/main.dart`. ✅

**Placeholder scan:** no TBD/TODO; every code step has full code. ✅
