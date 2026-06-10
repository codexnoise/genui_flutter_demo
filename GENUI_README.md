# GenUI Test — Flutter 3.44.1 + Gemini (free)

Proyecto de prueba del **GenUI SDK** (paquete `genui`, alpha) de Flutter.
GenUI hace que un LLM **genere la UI** (widgets) a partir de la conversación,
devolviendo JSON en formato A2UI que el SDK renderiza con widgets reales.

## Stack

- **Flutter:** 3.44.1 (fijado por fvm en `.fvmrc`)
- **Paquetes:** `genui` ^0.9.2 + `google_generative_ai` ^0.4.7
- **Backend de IA:** Gemini `gemini-2.5-flash` vía API key gratuita de Google AI Studio

## Requisitos

1. **API key de Gemini (gratis):** https://aistudio.google.com/apikey
   - El tier free tiene rate limits bajos (~pocas req/min) — suficiente para probar.
2. Flutter 3.44.1 vía fvm (ya configurado en el proyecto).

## Cómo correr

La API key se inyecta vía `env.json` (ya está en `.gitignore`, no se commitea).

1. Pon tu key en `env.json` (reemplaza el placeholder):
   ```json
   { "GEMINI_API_KEY": "tu_key_real" }
   ```
2. Corre con `--dart-define-from-file`:
   ```bash
   # Web (Chrome) — no requiere entitlements
   fvm flutter run -d chrome --dart-define-from-file=env.json

   # macOS desktop — el entitlement de red ya está agregado
   fvm flutter run -d macos --dart-define-from-file=env.json

   # Android (emulador o device) — permiso INTERNET ya agregado
   fvm flutter run -d emulator-5554 --dart-define-from-file=env.json
   # o simplemente, si solo hay un device:
   fvm flutter run --dart-define-from-file=env.json

   # iOS (simulador/device) — HTTPS permitido por defecto, sin config extra
   fvm flutter run -d ios --dart-define-from-file=env.json
   ```

   > Mobile: Android necesita el permiso `INTERNET` (ya añadido al
   > `AndroidManifest.xml`). iOS no requiere nada extra porque la API de Gemini
   > es HTTPS (ATS lo permite). El sandbox/entitlements solo aplica a macOS.

> `env.example.json` es la plantilla de referencia (sí se commitea).
> `env.json` con la key real queda ignorado por git.

## Cómo probarlo

Escribe prompts que pidan UI, por ejemplo:

- `muéstrame un carrusel de 3 productos de ejemplo`
- `un formulario para planear un viaje con sliders y date pickers`
- `una lista de tareas con checkboxes`

Gemini devolverá la descripción A2UI y la app renderiza los widgets en vivo.

## Arquitectura (en `lib/main.dart`)

```
TextField (usuario)
   → Conversation.sendRequest(ChatMessage.user)
   → A2uiTransportAdapter.onSend  → Gemini.generateContentStream
   → addChunk(chunk)  (parsea A2UI)
   → SurfaceController (actualiza estado)
   → Surface widget (renderiza la UI generada)
```

Piezas clave:
- `BasicCatalogItems.asCatalog()` — vocabulario de widgets que la IA puede usar.
- `PromptBuilder.chat(catalog:).systemPromptJoined()` — system prompt que instruye
  el formato A2UI (ojo: son ~3k–5k tokens).
- `Surface(surfaceContext: controller.contextFor(id))` — renderiza cada surface.

## Notas

- `genui` está en **alpha** (0.9.x) — la API puede cambiar entre versiones.
- Para usar **Claude** en lugar de Gemini, se reemplaza el cuerpo de `_onSendToLLM`
  por llamadas a la Anthropic API (requiere API key de pago, separada de Claude Max).
