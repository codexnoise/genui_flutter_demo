# Charla — GenUI SDK · Build with AI (Google)

> Borrador de la charla/demo del **GenUI SDK** de Flutter (recién lanzado) usando
> Gemini. Stack 100% Google: **Flutter + Gemini + GenUI**.
>
> Estado del proyecto demo: `genui_test/` — Flutter 3.44.1, `genui ^0.9.2`,
> `google_generative_ai ^0.4.7`. Corre en web, macOS, Android e iOS.

---

## 0. Antes de la charla: pruébalo tú

1. Saca una API key gratis: https://aistudio.google.com/apikey
2. Pégala en `env.json`:
   ```json
   { "GEMINI_API_KEY": "tu_key" }
   ```
3. Corre:
   ```bash
   cd genui_test
   fvm flutter run -d chrome --dart-define-from-file=env.json
   # o en el emulador Android:
   fvm flutter run -d emulator-5554 --dart-define-from-file=env.json
   ```
4. Escribe prompts (ver sección 5) y observa cómo Gemini construye la UI.

**Qué mirar mientras pruebas:**
- ¿Qué tan rápido empieza a renderizar? (streaming)
- ¿Qué widgets del catálogo base usa? ¿Cuáles ignora?
- ¿Con qué prompts falla o devuelve JSON raro? → esos NO van a la demo.
- Anota 3-4 prompts que funcionen **siempre**: esos son los de la charla.

---

## 1. Idea central (el "pitch" de una frase)

> "¿Y si la IA no te respondiera con texto, sino **construyendo la interfaz**?"

GenUI convierte la respuesta del modelo en **widgets Flutter reales e
interactivos** (formularios, carruseles, sliders), no en texto ni imágenes.
Es el puente entre una conversación y una experiencia gráfica.

---

## 2. Por qué encaja en Build with AI

- **Stack 100% Google** — Flutter, Gemini, GenUI. Cero dependencias externas.
- **Recién lanzado** — novedad real, no algo que la audiencia ya vio.
- **Diferente a lo típico** — no es otro chatbot; genera UI nativa.
- **Reproducible hoy mismo** — tier gratis de Gemini + fvm.
- **Demo visual** — el "wow" es inmediato y se entiende sin explicar.

---

## 3. Cómo funciona (el modelo mental para explicar en slides)

```
Usuario escribe un prompt
   │
   ▼
Conversation.sendRequest(ChatMessage.user)
   │
   ▼
A2uiTransportAdapter.onSend ──► Gemini.generateContentStream
   │                                   │ (system prompt = catálogo + reglas A2UI)
   │  ◄── chunks de texto (JSON A2UI) ─┘
   ▼
transport.addChunk(chunk)  ──► parsea a mensajes A2UI
   │
   ▼
SurfaceController actualiza el estado
   │
   ▼
Surface widget  ──►  renderiza la UI generada (¡widgets reales!)
   │
   ▼
Usuario interactúa (botón, slider) ──► vuelve al modelo como contexto
```

**3 conceptos clave para la audiencia:**
1. **Catálogo** = el "vocabulario" de widgets que la IA puede usar.
2. **A2UI** = el formato JSON con el que el modelo describe la UI.
3. **Surface** = un lienzo donde se renderiza cada UI generada.

---

## 4. Estructura sugerida (~20-25 min)

| # | Sección | Tiempo | Qué pasa |
|---|---------|--------|----------|
| 1 | **Hook** | 2 min | Demo en vivo de 1 prompt. Sin explicar nada todavía. |
| 2 | **El problema** | 3 min | Chatbots devuelven texto; las apps necesitan UI. La brecha. |
| 3 | **Qué es GenUI** | 5 min | El loop usuario↔Gemini↔widgets. Catálogo, A2UI, Surface. |
| 4 | **Demo / live coding** | 8-10 min | Flujo real + clímax: **registrar un widget propio**. |
| 5 | **Cómo lo construyes** | 3 min | fvm, key gratis, `--dart-define`. "Pueden hacerlo hoy." |
| 6 | **Cierre** | 2 min | Es alpha → invitación a experimentar. Roadmap/feedback. |

**El clímax de la demo:** agregar un **widget custom** al catálogo y ver que
Gemini lo usa. Ahí la audiencia entiende el poder real (no son widgets
predefinidos: la IA compone CON TU vocabulario).

---

## 5. Prompts de demo (probar y curar)

Marca con ✅ los que te funcionen consistentemente. Lleva solo esos a la charla.

**Formularios:**
- [ ] "Arma un formulario para planear un viaje: destino, fechas con date picker, y un slider de presupuesto."
- [ ] "Crea un formulario de registro con nombre, email y un switch para términos."

**Listas / selección:**
- [ ] "Muéstrame un carrusel de 3 productos de ejemplo con título, precio y un botón."
- [ ] "Una lista de tareas con checkboxes."

**Interactivo / multi-turno:**
- [ ] "Dame opciones para cenar esta noche" → luego: "ahora solo las vegetarianas."

> Tip: prompts concretos y acotados funcionan mejor que vagos. Pide widgets que
> SÍ estén en el catálogo (`BasicCatalogItems`).

---

## 6. Riesgos y mitigaciones (checklist de seguridad de demo)

| Riesgo | Mitigación | Hecho |
|---|---|---|
| Es **alpha** (API cambia) | Fijar versión exacta en pubspec. No actualizar antes de la charla | [ ] |
| **Rate limits** del free tier | Key de respaldo / billing solo para el día | [ ] |
| **Latencia** en vivo | `gemini-2.5-flash`, prompts cortos, presentar streaming como feature | [ ] |
| **JSON malformado** del modelo | Probar cada prompt 15-20 veces; quedarse con los fiables | [ ] |
| **Red caída** en el venue | **VIDEO DE RESPALDO grabado** de cada demo | [ ] |
| Catálogo base soso | Widget custom como momento estrella | [ ] |

**Regla de oro:** nunca dependas 100% de la red en vivo. Graba todo.

---

## 7. Setup que la audiencia necesita (para el slide "hazlo tú")

```bash
# 1. Instalar fvm y Flutter 3.44.1
brew install fvm
fvm install 3.44.1

# 2. Crear proyecto y añadir deps
fvm spawn 3.44.1 create mi_genui && cd mi_genui
fvm flutter pub add genui google_generative_ai

# 3. API key gratis: https://aistudio.google.com/apikey
#    → env.json: { "GEMINI_API_KEY": "..." }

# 4. Correr
fvm flutter run --dart-define-from-file=env.json
```

---

## 8. Pendientes para preparar la demo

- [ ] Probar el flujo end-to-end con mi propia key.
- [ ] Curar 3-4 prompts que funcionen siempre.
- [ ] Agregar un **widget custom** al catálogo (momento "wow").
- [ ] Grabar videos de respaldo de cada demo.
- [ ] Armar slides (usar el diagrama de la sección 3).
- [ ] Ensayar el timing (sección 4).

---

## 9. Notas técnicas / gotchas encontrados

- El README oficial de `genui` 0.9.2 tiene **firmas desactualizadas**:
  - Usa `Surface(host:...)` → lo correcto es `Surface(surfaceContext: controller.contextFor(id))`.
  - Menciona `CoreCatalogItems` → en el paquete es `BasicCatalogItems`.
- `genui` y `google_generative_ai` **ambos exportan `Content`/`TextPart`** →
  hay que aliasar uno de los imports (en el demo: `google_generative_ai as llm`).
- El system prompt que genera `PromptBuilder.chat()` pesa **~3k-5k tokens**.
- Backend libre sin Firebase: `google_generative_ai` + key directa de AI Studio.
- Para usar **Claude** en vez de Gemini: reemplazar el cuerpo de `_onSendToLLM`
  por la Anthropic API (key de pago, no incluida en Claude Max/Pro).
