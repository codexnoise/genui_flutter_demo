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
