// Pantalla inicial que permite elegir entre las dos demos de GenUI:
//
//  1. Chat libre   → GenUiHomePage (escribes un prompt, Gemini genera la UI).
//  2. DevFest demo  → DevFestDemoPage (tocas una persona y arma su agenda).
//
// Ambas comparten el mismo catálogo y setup de Gemini; el launcher solo navega.

import 'package:flutter/material.dart';

import 'demo/devfest_demo_page.dart';
import 'main.dart' show GenUiHomePage;

class HomeLauncherPage extends StatelessWidget {
  const HomeLauncherPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        title: const Text('GenUI Demos'),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: ListView(
              shrinkWrap: true,
              padding: const EdgeInsets.all(24),
              children: [
                Text(
                  'Elige una demo',
                  style: Theme.of(context).textTheme.headlineSmall,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Text(
                  'Dos formas de ver al modelo generar la UI en vivo.',
                  style: Theme.of(context).textTheme.bodyMedium,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 24),
                _DemoCard(
                  icon: Icons.chat_bubble_outline,
                  title: 'Chat libre',
                  subtitle:
                      'Escribe un prompt y Gemini genera la UI (carruseles, '
                      'formularios, listas…).',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) =>
                          const GenUiHomePage(title: 'GenUI · Chat libre'),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                _DemoCard(
                  icon: Icons.event_available_outlined,
                  title: 'DevFest demo',
                  subtitle:
                      'Toca a un asistente y Gemini arma su agenda '
                      'personalizada del DevFest Ecuador 2025.',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const DevFestDemoPage(),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DemoCard extends StatelessWidget {
  const _DemoCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Row(
            children: [
              CircleAvatar(
                radius: 28,
                backgroundColor: scheme.primaryContainer,
                child: Icon(icon, color: scheme.onPrimaryContainer, size: 28),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right),
            ],
          ),
        ),
      ),
    );
  }
}
