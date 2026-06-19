import 'session.dart';

/// Result of checking one AI-generated [SessionCard] against the real agenda.
///
/// "Detect, don't touch": the UI still renders whatever Gemini produced; this
/// only tells us whether the card is faithful so we can flag deviations.
class CardValidation {
  const CardValidation({
    required this.existsInAgenda,
    required this.mismatches,
    this.matched,
  });

  /// True if a session with the same title exists in the loaded agenda.
  /// When false, the model invented (hallucinated) the session.
  final bool existsInAgenda;

  /// Human-readable field deviations (e.g. wrong room/speaker) for a card that
  /// DOES exist in the agenda but whose details Gemini altered. Empty when the
  /// card is faithful or when it was invented.
  final List<String> mismatches;

  /// The real agenda session this card matched, if any.
  final Session? matched;

  /// True only when the card maps to a real session with no altered fields.
  bool get isClean => existsInAgenda && mismatches.isEmpty;
}

String _norm(String s) => s.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');

/// The agenda exposed to the [SessionCard] catalog builder for live validation.
/// Populated by `DevFestDemoPage` once the agenda asset is parsed.
List<Session> liveAgenda = const [];

/// Validates a generated SessionCard's fields against [agenda].
///
/// Matches by title (case/whitespace-insensitive). Empty generated fields are
/// ignored — a missing optional value is not a deviation, only a *wrong* one is.
CardValidation validateCardAgainstAgenda({
  required List<Session> agenda,
  required String title,
  String time = '',
  String speaker = '',
  String room = '',
  String track = '',
}) {
  final wantedTitle = _norm(title);

  Session? match;
  for (final s in agenda) {
    if (_norm(s.title) == wantedTitle) {
      match = s;
      break;
    }
  }

  if (match == null) {
    return const CardValidation(existsInAgenda: false, mismatches: []);
  }

  final mismatches = <String>[];
  void check(String label, String got, String real) {
    if (got.trim().isEmpty) return; // model didn't send it → not a deviation
    if (_norm(got) != _norm(real)) {
      mismatches.add("$label: '$got' ≠ '$real'");
    }
  }

  check('time', time, match.time);
  check('speaker', speaker, match.speaker);
  check('room', room, match.room);
  check('track', track, match.track);

  return CardValidation(
    existsInAgenda: true,
    mismatches: mismatches,
    matched: match,
  );
}
