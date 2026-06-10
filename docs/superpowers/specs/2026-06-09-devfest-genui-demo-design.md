# Demo GenUI — "Tu agenda del DevFest Ecuador 2025, por IA"

**Fecha:** 2026-06-09
**Contexto:** Demo para una charla "Build with AI" de Google Developers Groups.
**Proyecto:** `genui_test` (Flutter 3.44.1 + GenUI SDK `genui ^0.9.2` + Gemini `gemini-2.5-flash`).

## Objetivo

Demo sencillo pero llamativo de GenUI donde la UI se genera **desde datos / un
botón, sin input de texto**. Mensaje clave (híbrido): **la IA arma la UI sola**
(no se escribe código ni prompts en vivo) **y la personaliza por usuario**.

El demo está **listo para usarse** (no se construye en vivo), dura **4-6 min**, y
corre **en vivo con plan B**: llamadas reales a Gemini con fallback A2UI
cacheado para que nunca falle en escenario.

## Idea en una frase

Una pantalla con **5 asistentes** (personas con intereses distintos). Al tocar
una, la app envía *su perfil + la agenda completa del evento* a Gemini, que
devuelve una **agenda personalizada nativa** (sesiones recomendadas en orden de
horario, con el porqué). Cambias de persona → agenda totalmente distinta.

## Las 5 personas

| ID | Persona | Rol | Intereses | Comportamiento esperado de la IA |
|----|---------|-----|-----------|----------------------------------|
| `daniela` | 👩‍💻 Daniela | Mobile dev | Flutter, Android, Mobile | destacar charlas Flutter/Android/mobile |
| `mateo` | 🤖 Mateo | AI/ML | AI, ML, Cloud | agentes IA, Gemini CLI, ADK en Kubernetes |
| `valeria` | 🛡️ Valeria | Backend/Security | Cloud, Security, Architecture | seguridad backend, arquitectura, cloud |
| `carlos` | 🎨 Carlos | Frontend/Web | Web, JavaScript, UI/UX | agentes IA en el navegador, web, frontend |
| `beto` | 🤷 Tío Beto | Vino por casualidad | *ninguno* (vino por el almuerzo / acompañando) | **caso límite:** sin tecnicismos; recomienda lo accesible y social (soft skills, networking, almuerzo, opening/closing) con tono cálido |

**Momento estrella:** tras 4 agendas técnicas distintas, al tocar a Tío Beto la
IA le arma un plan amable y humano en vez de abrumarlo. Demuestra que el LLM
*razona sobre el contexto*, no solo filtra por keywords.

## Datos (asset fijo)

`assets/devfest_agenda.json` — ~18 sesiones. Incluye las **6 reales** de la
agenda pública de DevFest Ecuador 2025 (29 nov 2025, USFQ Quito) más ~12
sesiones **realistas/ilustrativas** de tracks faltantes (Flutter, Android, Web,
Cloud, Data, Security) para que la personalización se note.

Sesiones reales (de https://www.gdgecuador.com/schedule):
- 9:25 — "Creando Agentes IA en el navegador usando JavaScript" — Erick Wendel — AI/Web — Salón Azul
- 10:20 — "¿El compilador puede hacer code review por ti?" — Frank Moreno — Software Architecture — Casa Blanca
- 11:15 — "Remote Work and Job Best Practices" — Jairo Suárez — Soft Skills — D128
- 12:10 — "Google ADK en Kubernetes: Acelera tus Agentes IA" — Cami Martins — Cloud/AI — M309
- 14:25 — "Seguridad en el backend: lo que los devs olvidan" — Laura Sanabria — Web/Security — M202
- 15:20 — "Gemini CLI: AI in Your Dev Loop" — Adrian Catalan — AI — M302

Esquema por sesión: `id, title, speaker, track, time, room, level, lang,
illustrative` (bool — `true` para las sesiones agregadas).

## Arquitectura

Reutiliza el pipeline existente de `lib/main.dart`
(`Conversation` + `A2uiTransportAdapter` + `SurfaceController`).

```
DevFestDemoPage (Flutter normal — el "cascarón")
 ├─ Fila de 5 chips de persona  ← tap, SIN input de texto
 ├─ Badge "✨ Generando con Gemini…" mientras streamea (enfatiza que es real)
 └─ Surface de GenUI            ← renderiza la agenda generada
        ▲
        │ al tocar persona:
   sendRequest( perfil + agenda.json )  →  Gemini  →  A2UI  →  SessionCards
```

### Componentes

- **`DevFestDemoPage`** (nuevo): el cascarón. Fila de personas + `Surface`.
  Pasa a ser el `home` de la app. La página de chat actual queda accesible
  (p.ej. botón en el AppBar) pero no es el home.
- **`SessionCard`** (nuevo `CatalogItem`, patrón igual a `ProductCard`):
  hora, título, speaker, salón, badge de track, realce "⭐ recomendada para ti"
  y opcionalmente el motivo. Se registra en el catálogo junto a `ProductCard`.
- **Personas** (datos fijos): lista de 5 perfiles (`id, name, emoji, role,
  interests[]`).
- **Prompt builder del demo:** construye el mensaje con el perfil de la persona
  + el JSON de la agenda + instrucciones (orden por horario, usar `SessionCard`,
  explicar el porqué, y manejar con calidez el caso sin intereses técnicos).

### Flujo live + fallback (plan B en escenario)

1. Al tocar persona → intenta **Gemini en vivo** (badge de "generando" visible).
2. Si la llamada falla (sin red / rate limit / timeout) → `try/catch` carga un
   A2UI cacheado desde `assets/fallback/<personaId>.json` y lo renderiza por el
   mismo `Surface`. **Nunca falla en vivo.**
3. Los fallbacks se generan **antes** con una "corrida de captura": correr el
   demo con red guarda el A2UI real por persona. Si alguno falta, se deja un
   fallback mínimo hecho a mano.

## Alcance (YAGNI)

- ✅ 5 personas, sin input de texto, `home = DevFestDemoPage`.
- ✅ Reúso del pipeline GenUI existente y de `ProductCard` (queda en el catálogo).
- ❌ Sin edición, sin backend, sin login, sin más de 5 personas.
- ❌ Sin internacionalización ni theming avanzado más allá de lo que ya hay.

## Verificación

Tests de lo determinista (la salida del LLM no se testea por no determinista):
- La agenda (`devfest_agenda.json`) carga y parsea las ~18 sesiones.
- Las 5 personas renderizan en la fila.
- `SessionCard` dibuja correctamente desde un A2UI de ejemplo.
- El fallback se carga y renderiza cuando se fuerza el error de red.

## Riesgos / mitigaciones

- **Wifi del venue / rate limit del tier free** → fallback A2UI cacheado por persona.
- **Latencia del LLM en vivo** → badge de "generando" + streaming visible; fallback rápido.
- **Versión de GenUI alpha (0.9.x)** → API ya validada en esta sesión con `ProductCard`.
- **Datos ilustrativos vs reales** → marcados con `illustrative: true`; honestidad en la charla.
