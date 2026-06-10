// Demo mínima del GenUI SDK (alpha) usando Gemini (Google AI Studio, tier free).
//
// El backend de IA es `google_generative_ai`, que se conecta a Gemini con una
// API key directa (gratuita) de https://aistudio.google.com/apikey
//
// Ejecutar con la key inyectada por --dart-define:
//   fvm flutter run --dart-define=GEMINI_API_KEY=TU_KEY
//
// genui pide al modelo que devuelva UI en formato A2UI (JSON); este archivo
// solo orquesta: manda el texto del usuario a Gemini, va alimentando los chunks
// al transport, y renderiza cada "surface" que el modelo genera.

import 'package:flutter/material.dart';
import 'package:genui/genui.dart';
// google_generative_ai también exporta `Content`, `TextPart`, etc., que chocan
// con los de genui; lo aliasamos como `llm` para desambiguar.
import 'package:google_generative_ai/google_generative_ai.dart' as llm;

import 'product_card.dart';
import 'demo/devfest_demo_page.dart';

/// API key de Gemini, inyectada en build/run con:
///   --dart-define=GEMINI_API_KEY=...
const String kGeminiApiKey = String.fromEnvironment('GEMINI_API_KEY');

void main() {
  runApp(const GenUiDemoApp());
}

class GenUiDemoApp extends StatelessWidget {
  const GenUiDemoApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'GenUI Demo',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
        useMaterial3: true,
      ),
      home: const DevFestDemoPage(),
    );
  }
}

class GenUiHomePage extends StatefulWidget {
  const GenUiHomePage({super.key, required this.title});

  final String title;

  @override
  State<GenUiHomePage> createState() => _GenUiHomePageState();
}

class _GenUiHomePageState extends State<GenUiHomePage> {
  late final SurfaceController _controller;
  late final A2uiTransportAdapter _transport;
  late final Conversation _conversation;
  late final llm.GenerativeModel _model;

  final _textController = TextEditingController();
  final _surfaceIds = <String>[];

  // Historial de la conversación que se le reenvía a Gemini en cada turno
  // para que mantenga contexto.
  final _history = <llm.Content>[];

  bool _waiting = false;

  @override
  void initState() {
    super.initState();

    // 1. Catálogo de widgets que la IA puede usar. La MISMA instancia debe ir
    //    al controller (para renderizar) y al PromptBuilder (para el prompt).
    // Catálogo base + nuestro widget personalizado. La MISMA instancia va al
    // controller (para renderizar ProductCard) y al PromptBuilder (para que
    // Gemini sepa que existe y la pueda "ordenar" en el JSON A2UI).
    final catalog = BasicCatalogItems.asCatalog().copyWith(
      newItems: [productCard],
    );

    // 2. Controller que gestiona las surfaces generadas.
    _controller = SurfaceController(catalogs: [catalog]);

    // 3. Transport: recibe los chunks de texto del LLM y los parsea a A2UI.
    _transport = A2uiTransportAdapter(onSend: _onSendToLLM);

    // 4. Conversation: orquesta el ciclo usuario <-> IA <-> UI.
    _conversation = Conversation(
      controller: _controller,
      transport: _transport,
    );

    _conversation.events.listen((event) {
      if (event is ConversationSurfaceAdded) {
        setState(() => _surfaceIds.add(event.surfaceId));
      } else if (event is ConversationSurfaceRemoved) {
        setState(() => _surfaceIds.remove(event.surfaceId));
      }
    });

    // 5. Modelo Gemini con el system prompt de genui (instruye el formato A2UI).
    final systemPrompt =
        PromptBuilder.chat(catalog: catalog).systemPromptJoined();
    _model = llm.GenerativeModel(
      model: 'gemini-2.5-flash',
      apiKey: kGeminiApiKey,
      systemInstruction: llm.Content.system(systemPrompt),
    );
  }

  // Puente entre genui y Gemini: manda el mensaje, stream-ea la respuesta y
  // alimenta cada chunk al transport para que se parsee y renderice en vivo.
  Future<void> _onSendToLLM(ChatMessage message) async {
    _history.add(llm.Content.text(message.text));

    final buffer = StringBuffer();
    final stream = _model.generateContentStream(_history);
    await for (final response in stream) {
      final chunk = response.text;
      if (chunk != null && chunk.isNotEmpty) {
        buffer.write(chunk);
        _transport.addChunk(chunk);
      }
    }

    // Guardamos la respuesta del modelo en el historial (rol "model").
    _history.add(llm.Content('model', [llm.TextPart(buffer.toString())]));
  }

  Future<void> _sendMessage(String text) async {
    if (text.trim().isEmpty || _waiting) return;
    if (kGeminiApiKey.isEmpty) {
      _showSnack(
          'Falta GEMINI_API_KEY. Corre con --dart-define=GEMINI_API_KEY=...');
      return;
    }
    _textController.clear();
    setState(() => _waiting = true);
    try {
      await _conversation.sendRequest(ChatMessage.user(text));
    } catch (e) {
      _showSnack('Error llamando a Gemini: $e');
    } finally {
      if (mounted) setState(() => _waiting = false);
    }
  }

  void _showSnack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(SnackBar(content: Text(msg)));
  }

  @override
  void dispose() {
    _textController.dispose();
    _conversation.dispose();
    _transport.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        title: Text(widget.title),
      ),
      body: Column(
        children: [
          if (kGeminiApiKey.isEmpty)
            const MaterialBanner(
              content: Text(
                'No hay API key. Ejecuta con '
                '--dart-define=GEMINI_API_KEY=tu_key',
              ),
              actions: [SizedBox.shrink()],
            ),
          Expanded(
            child: _surfaceIds.isEmpty
                ? const _EmptyState()
                : ListView.builder(
                    padding: const EdgeInsets.all(12),
                    itemCount: _surfaceIds.length,
                    itemBuilder: (context, index) {
                      final id = _surfaceIds[index];
                      return Card(
                        margin: const EdgeInsets.symmetric(vertical: 6),
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          // Renderiza la UI generada por la IA para esta surface.
                          child: Surface(
                            surfaceContext: _controller.contextFor(id),
                          ),
                        ),
                      );
                    },
                  ),
          ),
          if (_waiting) const LinearProgressIndicator(),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _textController,
                      onSubmitted: _sendMessage,
                      decoration: const InputDecoration(
                        border: OutlineInputBorder(),
                        hintText:
                            'Ej: "Arma un formulario para planear un viaje"',
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  FilledButton(
                    onPressed: _waiting
                        ? null
                        : () => _sendMessage(_textController.text),
                    child: const Text('Enviar'),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.auto_awesome,
                size: 48, color: Theme.of(context).colorScheme.primary),
            const SizedBox(height: 16),
            const Text(
              'Escribe un mensaje y Gemini generará la UI.\n'
              'Prueba: "muéstrame un carrusel de 3 productos" o\n'
              '"un formulario con sliders para planear un viaje".',
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
