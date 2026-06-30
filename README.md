# genui_test — GenUI SDK + Gemini (Flutter)

Demo del **GenUI SDK** (paquete `genui`, alpha 0.9.x) donde un LLM (**Gemini**)
**genera la UI** en lugar de texto. El modelo devuelve JSON en formato **A2UI** que
describe un árbol de widgets, y el SDK lo renderiza con widgets Flutter reales e
interactivos.

> El nombre del paquete en `pubspec.yaml` es `genui_test` — ese es el prefijo de
> import (`package:genui_test/...`).

## La demo activa: DevFest Ecuador 2025

La pantalla principal (`DevFestDemoPage`, `lib/demo/devfest_demo_page.dart`) es una
demo de conferencia: tocas la persona de un asistente y **Gemini construye su agenda
personalizada en vivo** a partir de la agenda real del evento.

El `lib/main.dart` aún contiene `GenUiHomePage`, un playground de chat libre con un
`TextField` (escribes un prompt y la IA genera la UI). **No está cableado como home**,
pero es la referencia más simple del loop básico de GenUI.

## Stack

- **Flutter:** 3.44.1 (fijado por fvm en `.fvmrc`)
- **Paquetes:** `genui` ^0.9.2 + `google_generative_ai` ^0.4.7
- **Backend de IA:** Gemini `gemini-2.5-flash` vía API key gratuita de Google AI Studio

## Requisitos

1. **Flutter 3.44.1 vía fvm** (ya configurado). Todos los comandos van por `fvm` —
   usar otra versión de Flutter puede romper contra la API alpha de `genui`.
2. **API key de Gemini (gratis):** https://aistudio.google.com/apikey
   - El tier free tiene rate limits bajos — suficiente para probar.
   - **La app corre sin key**: cae directo al fallback determinista (ver abajo), que
     es también cómo corren los widget tests (sin key, sin red).

## Cómo correr

La key se lee en tiempo de compilación vía `const String.fromEnvironment('GEMINI_API_KEY')`
y se inyecta con `--dart-define-from-file`. Ponla en `env.json` (gitignored;
`env.example.json` es la plantilla commiteada):

```json
{ "GEMINI_API_KEY": "tu_key_real" }
```

```bash
fvm flutter pub get                  # instalar deps

# Web (Chrome) — no requiere entitlements
fvm flutter run -d chrome --dart-define-from-file=env.json

# macOS desktop — el entitlement de red ya está agregado
fvm flutter run -d macos --dart-define-from-file=env.json

# Android (emulador o device) — permiso INTERNET ya agregado
fvm flutter run -d emulator-5554 --dart-define-from-file=env.json

# iOS (simulador/device) — HTTPS permitido por defecto, sin config extra
fvm flutter run -d ios --dart-define-from-file=env.json

# o, si solo hay un device conectado:
fvm flutter run --dart-define-from-file=env.json
```

> Mobile: Android necesita el permiso `INTERNET` (ya añadido al `AndroidManifest.xml`).
> iOS no requiere nada extra porque la API de Gemini es HTTPS (ATS lo permite). El
> sandbox/entitlements solo aplica a macOS.

## Comandos de desarrollo

```bash
fvm flutter analyze                          # lint (flutter_lints/flutter.yaml)
fvm flutter test                             # todos los tests
fvm flutter test test/session_test.dart      # un archivo
fvm flutter test --name "fallback"           # por substring del nombre
```

## Arquitectura

### El render loop de GenUI (`lib/demo/devfest_demo_page.dart`)

```
tap de usuario/persona
  → Conversation.sendRequest(ChatMessage.user(prompt))
  → A2uiTransportAdapter.onSend  → Gemini.generateContentStream(...)
  → transport.addChunk(chunk)    (streamea + parsea JSON A2UI)
  → SurfaceController actualiza estado, emite ConversationSurfaceAdded
  → Surface(surfaceContext: controller.contextFor(id))  renderiza widgets reales
```

Piezas clave (la **misma instancia de `catalog`** debe llegar al controller y al
`PromptBuilder`):

- **Catalog** = vocabulario de widgets que el modelo puede usar:
  `BasicCatalogItems.asCatalog().copyWith(newItems: [productCard, sessionCard])`.
- **System prompt** = `PromptBuilder.chat(catalog: catalog).systemPromptJoined()` —
  instruye el formato A2UI e incrusta el catálogo (~3k–5k tokens).
- **A2UI** = el JSON que emite el modelo: lista plana de nodos, el root tiene
  `"id": "root"` y los componentes referencian hijos por id.

### Catalog items custom (el "wow" de la demo)

Un `CatalogItem` tiene cuatro partes: `name` (lo que el modelo escribe en el JSON),
`dataSchema` (con `S.object`/`S.string` de `json_schema_builder`, va al system prompt),
`widgetBuilder` (Flutter normal que lo renderiza) y `exampleData` (few-shot JSON).
Ver `lib/product_card.dart` y `lib/demo/session_card.dart`.

- `SessionCardView` (`lib/demo/session_card_view.dart`) es un **widget visual puro sin
  dependencia de GenUI** — deliberadamente, para reusarlo tanto en el `sessionCard`
  (path live) como en el fallback determinista (path offline).

### Fallback / "plan B" (red de seguridad para la demo)

La demo nunca debe fallar en escenario, así que la generación degrada en tres etapas
(`_runFallback` + `_selectPersona`):

1. **Live** — Gemini streamea A2UI, renderizado vía `Surface`.
2. **Replay de A2UI cacheado** — si live falla, carga `assets/fallback/<persona-id>.json`
   (un A2UI crudo capturado antes) y lo alimenta a `transport.addChunk`.
   *(El dir de fallback hoy solo tiene `.gitkeep` — capturar respuestas reales del
   `debugPrint('FALLBACK[...]')` en `_onSendToLLM` y guardarlas aquí para habilitar
   esta etapa.)*
3. **Dart determinista** — `sessionsForPersona()` (`lib/demo/session.dart`) filtra la
   agenda por interés de la persona y renderiza `SessionCardView`s directo.

`Conversation.sendRequest` **no relanza** la excepción: las fallas llegan como evento
`ConversationError` en `_conversation.events` y el listener dispara `_runFallback`. Sin
API key, corta directo al fallback antes de cualquier llamada de red.

### Detección de alucinaciones (`lib/demo/agenda_validation.dart`)

Nada en el SDK obliga al modelo a ceñirse a la agenda real. Cada `SessionCard` generado
se valida contra la agenda cargada (`validateCardAgainstAgenda`, función pura y testeada,
matchea por título normalizado). La política es **detect-only**: la card renderiza los
datos de Gemini tal cual, pero las sesiones inventadas o alteradas reciben un
`debugPrint('⚠️ [AGENDA] …')` y un banner de color en `SessionCardView` (rojo =
inventada, naranja = campos alterados).

### Datos

- `assets/devfest_agenda.json` — la agenda completa, cargada vía `rootBundle` en
  `_loadAgenda`. `Session.listFromJson` la parsea (pura + testeada).
- `lib/demo/persona.dart` — `kPersonas`, 5 asistentes fijos. **El orden importa**:
  cuatro personas técnicas y luego "Tío Beto" (`interests` vacío) como edge case.
- `lib/demo/demo_prompt.dart` — `buildDemoMessage` arma la tarea en lenguaje natural
  que se envía a Gemini.

## Gotchas

- `genui` y `google_generative_ai` **ambos exportan `Content` / `TextPart`**. Importa
  siempre el paquete de Gemini con alias: `import 'package:google_generative_ai/...' as llm;`.
- `genui` está en **alpha** — su README público tiene firmas desactualizadas. Uso
  correcto aquí: `Surface(surfaceContext: controller.contextFor(id))` (no `host:`) y
  `BasicCatalogItems` (no `CoreCatalogItems`).
- Para usar **Claude** en lugar de Gemini, reemplaza el cuerpo de `_onSendToLLM` por
  llamadas a la Anthropic API (API key de pago, separada).

## Docs de referencia en el repo

- `CHARLA_BUILD_WITH_AI.md` — el guion/plan de la charla que respalda este proyecto.
- `docs/superpowers/specs/` y `docs/superpowers/plans/` — spec de diseño y plan de
  implementación de la demo DevFest.
