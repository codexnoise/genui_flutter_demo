import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:genui/genui.dart';
import 'package:google_generative_ai/google_generative_ai.dart' as llm;

import '../product_card.dart';
import 'agenda_validation.dart';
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
      } else if (event is ConversationError) {
        // sendRequest NO relanza: la falla llega aquí. Disparamos el plan B.
        final p = _active;
        if (p != null) _runFallback(p);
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
    try {
      final raw = await rootBundle.loadString('assets/devfest_agenda.json');
      if (!mounted) return;
      final parsed = Session.listFromJson(raw);
      setState(() {
        _agendaJson = raw;
        _agenda = parsed;
      });
      // Expose the real agenda to the SessionCard catalog builder so it can flag
      // sessions the model invents or alters (detection only; UI is untouched).
      liveAgenda = parsed;
    } catch (e) {
      debugPrint('Error cargando la agenda: $e');
    }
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
    // CAPTURE: copia esta salida a assets/fallback/<persona>.json (Task 8).
    debugPrint('FALLBACK[${_active?.id}] >>>\n${buffer.toString()}\n<<< END');
  }

  Future<void> _selectPersona(Persona p) async {
    if (_generating) return;
    // Asegura que la agenda esté cargada antes de generar (evita prompt vacío).
    if (_agendaJson.isEmpty) {
      await _loadAgenda();
    }
    setState(() {
      _active = p;
      _surfaceIds.clear();
      _fallback = null;
      _generating = true;
      _status = '✨ Generando con Gemini…';
    });

    // Sin API key → directo al plan B (no tiene caso llamar a Gemini).
    if (kGeminiApiKey.isEmpty) {
      await _runFallback(p);
      if (mounted) setState(() => _generating = false);
      return;
    }

    // sendRequest NO relanza: si falla, llega como ConversationError al listener
    // (Change A), que dispara _runFallback. Aquí solo esperamos a que termine.
    await _conversation.sendRequest(
      ChatMessage.user(buildDemoMessage(p, _agendaJson)),
    );
    if (mounted) {
      setState(() {
        _generating = false;
        // Solo limpia el estado "Generando"; si el listener ya puso "Modo
        // offline" por un error, no lo pisamos.
        if (_status == '✨ Generando con Gemini…') _status = null;
      });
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
