import 'dart:convert';
import 'package:flutter/services.dart' show AssetBundle, rootBundle;
import 'persona.dart';

/// One agenda entry (a talk or a service item like lunch/networking).
class Session {
  const Session({
    required this.id,
    required this.title,
    required this.speaker,
    required this.track,
    required this.time,
    required this.room,
    required this.level,
    required this.lang,
    required this.illustrative,
  });

  final String id;
  final String title;
  final String speaker;
  final String track;
  final String time;
  final String room;
  final String level;
  final String lang;
  final bool illustrative;

  factory Session.fromMap(Map<String, Object?> m) => Session(
        id: m['id'] as String,
        title: m['title'] as String,
        speaker: m['speaker'] as String,
        track: m['track'] as String,
        time: m['time'] as String,
        room: m['room'] as String,
        level: m['level'] as String,
        lang: m['lang'] as String,
        illustrative: (m['illustrative'] as bool?) ?? false,
      );

  /// Parses a JSON array string into a list of sessions. Pure + testable.
  static List<Session> listFromJson(String jsonStr) {
    final list = jsonDecode(jsonStr) as List<Object?>;
    return list
        .map((e) => Session.fromMap(e as Map<String, Object?>))
        .toList();
  }
}

/// Loads the bundled agenda asset. Defaults to [rootBundle].
Future<List<Session>> loadAgenda([AssetBundle? bundle]) async {
  final b = bundle ?? rootBundle;
  final raw = await b.loadString('assets/devfest_agenda.json');
  return Session.listFromJson(raw);
}

/// Picks the sessions to show for a persona, sorted by start time.
///
/// - If the persona has interests, keep sessions whose `track` contains any
///   interest (case-insensitive). "AI" matches "Cloud/AI", etc.
/// - If the persona has NO interests (the "came by accident" case), keep the
///   accessible/social items: General service items, Soft Skills, and any
///   Intro-level session — never the advanced technical talks.
List<Session> sessionsForPersona(Persona p, List<Session> all) {
  bool keep(Session s) {
    if (p.interests.isEmpty) {
      return s.track == 'General' ||
          s.track.toLowerCase().contains('soft skills') ||
          (s.level == 'Intro' && s.track != 'General');
    }
    final track = s.track.toLowerCase();
    return p.interests.any((i) => track.contains(i.toLowerCase()));
  }

  final result = all.where(keep).toList()
    ..sort((a, b) => a.time.compareTo(b.time));
  return result;
}
