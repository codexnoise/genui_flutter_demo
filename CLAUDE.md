# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## What this is

A Flutter demo of the **GenUI SDK** (`genui`, alpha 0.9.x) where an LLM (Gemini) **generates the UI** instead of text. The model returns A2UI JSON describing a widget tree, and the SDK renders it with real, interactive Flutter widgets. The active screen (`DevFestDemoPage`) is a DevFest Ecuador 2025 conference demo: tap an attendee persona and Gemini builds that person's personalized agenda live.

`pubspec.yaml` package name is `genui_test` — that's the import prefix (`package:genui_test/...`).

## Commands

All Flutter commands MUST go through `fvm` — Flutter is pinned to **3.44.1** in `.fvmrc`. Using a different Flutter version may break against the alpha `genui` API.

```bash
fvm flutter pub get                  # install deps
fvm flutter analyze                  # lint (flutter_lints/flutter.yaml)
fvm flutter test                     # all tests
fvm flutter test test/session_test.dart           # single test file
fvm flutter test --name "fallback"   # single test by name substring

# Run the app — the Gemini API key is injected via --dart-define-from-file
fvm flutter run -d chrome  --dart-define-from-file=env.json
fvm flutter run -d macos   --dart-define-from-file=env.json
fvm flutter run            --dart-define-from-file=env.json   # only device attached
```

### API key

The key is read at compile time via `const String.fromEnvironment('GEMINI_API_KEY')`. Put it in `env.json` (gitignored; `env.example.json` is the committed template):

```json
{ "GEMINI_API_KEY": "..." }
```

Free key from https://aistudio.google.com/apikey. The free tier has low rate limits. **The app runs without a key** — it falls straight to the deterministic fallback (see below), which is also how the widget tests run (no key, no network).

## Architecture

### The GenUI render loop (`lib/demo/devfest_demo_page.dart`)

Four pieces are wired in `initState`, and the **same `catalog` instance must reach both** the controller (to render) and the `PromptBuilder` (so the model knows the vocabulary):

```
user/persona tap
  → Conversation.sendRequest(ChatMessage.user(prompt))
  → A2uiTransportAdapter.onSend  → Gemini.generateContentStream(...)
  → transport.addChunk(chunk)    (streams + parses A2UI JSON)
  → SurfaceController updates state, emits ConversationSurfaceAdded
  → Surface(surfaceContext: controller.contextFor(id))  renders real widgets
```

- **Catalog** = the widget vocabulary the model may use: `BasicCatalogItems.asCatalog().copyWith(newItems: [productCard, sessionCard])`.
- **System prompt** = `PromptBuilder.chat(catalog: catalog).systemPromptJoined()` — instructs the A2UI format and embeds the catalog. It's **~3k–5k tokens**; passed as `Content.system(...)` to the Gemini model.
- **A2UI** = the JSON the model emits: a flat list of nodes, root node has `"id": "root"`, components reference children by id.

### Custom catalog items (the "wow" of the demo)

A `CatalogItem` has four parts: `name` (what the model writes in JSON), `dataSchema` (built with `S.object`/`S.string` from `json_schema_builder` — goes into the system prompt), `widgetBuilder` (normal Flutter that renders it), and `exampleData` (few-shot JSON). See `lib/product_card.dart` and `lib/demo/session_card.dart`.

- `SessionCardView` (`lib/demo/session_card_view.dart`) is a **pure visual widget with no GenUI dependency** — deliberately, so it's reused by BOTH the `sessionCard` catalog item (live path) and the deterministic fallback (offline path).
- Both catalog `widgetBuilder`s use a tolerant `_str()` helper because the model sometimes wraps strings as `{"literalString": "..."}`.

### Fallback / "plan B" (demo safety net)

The demo must never fail on stage, so generation degrades in three stages (`_runFallback` + `_selectPersona`):

1. **Live** — Gemini streams A2UI, rendered via `Surface`.
2. **Cached A2UI replay** — if live fails, load `assets/fallback/<persona-id>.json` (a previously captured raw A2UI string) and feed it to `transport.addChunk`. *(The fallback dir currently only has `.gitkeep` — capture real responses from the `debugPrint('FALLBACK[...]')` line in `_onSendToLLM` and save them here to enable this stage.)*
3. **Deterministic Dart** — `sessionsForPersona()` (`lib/demo/session.dart`) filters the agenda by persona interest and renders `SessionCardView`s directly.

Critical detail: `Conversation.sendRequest` does **not** rethrow. Failures arrive as a `ConversationError` event on `_conversation.events` — the listener triggers `_runFallback`. No API key short-circuits straight to fallback before any network call.

### Agenda validation / hallucination detection (`lib/demo/agenda_validation.dart`)

Nothing in the SDK forces the model to stick to the real agenda — the only constraint is a sentence in `buildDemoMessage`. So every generated `SessionCard` is validated against the loaded agenda (`validateCardAgainstAgenda`, a pure, tested function matching by normalized title). Policy is **detect-only**: the card still renders Gemini's data verbatim, but invented or altered sessions get a `debugPrint('⚠️ [AGENDA] …')` and a colored warning banner on `SessionCardView` (red = invented, orange = altered fields). The real agenda reaches the top-level `sessionCard` builder via the module-level `liveAgenda`, set in `_loadAgenda`. To turn this into hard enforcement (drop/correct bad cards) instead of just flagging, change the policy at the `sessionCard` builder.

### Data

- `assets/devfest_agenda.json` — the full conference agenda, loaded via `rootBundle` in `_loadAgenda`. `Session.listFromJson` parses it (pure + tested).
- `lib/demo/persona.dart` — `kPersonas`, 5 fixed attendees. **Order matters**: four technical personas, then "Tío Beto" (empty `interests`) as the edge case that exercises the no-interest branch in both `sessionsForPersona` and `buildDemoMessage`.
- `lib/demo/demo_prompt.dart` — `buildDemoMessage` builds the natural-language task sent to Gemini (the A2UI-format instruction lives in the system prompt, not here).

### State & navigation

Plain `StatefulWidget` + `setState`. No state-management package, no router — `MaterialApp.home` goes directly to `DevFestDemoPage`. `lib/main.dart` still contains `GenUiHomePage`, an older free-form chat playground (keeps a `_history` for multi-turn context) that is **not currently wired as home** but is the simpler reference for the bare GenUI loop.

## Gotchas

- `genui` and `google_generative_ai` **both export `Content` / `TextPart`**. Always import the Gemini package aliased: `import 'package:google_generative_ai/...' as llm;`.
- `genui` is **alpha** — its public README has stale signatures. Correct usage here: `Surface(surfaceContext: controller.contextFor(id))` (not `host:`), and `BasicCatalogItems` (not `CoreCatalogItems`).
- To swap Gemini for Claude, replace the body of `_onSendToLLM` with Anthropic API calls (separate paid key).

## Reference docs in repo

- `README.md` — setup + run details per platform, plus full architecture overview.
- `CHARLA_BUILD_WITH_AI.md` — the talk script/demo plan this project backs.
- `docs/superpowers/specs/` and `docs/superpowers/plans/` — the design spec and implementation plan for the DevFest demo.
