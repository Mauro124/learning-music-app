import 'package:meta/meta.dart';

import '../../domain/entities/peer_challenge.dart';

@immutable
class ChallengesState {
  const ChallengesState({required this.challenges});

  factory ChallengesState.initial() => ChallengesState(challenges: _seed());

  final List<PeerChallenge> challenges;

  PeerChallenge? findByCode(String code) {
    final normalized = code.trim().toUpperCase();
    for (final c in challenges) {
      if (c.code.toUpperCase() == normalized) return c;
    }
    return null;
  }

  ChallengesState copyWith({List<PeerChallenge>? challenges}) {
    return ChallengesState(challenges: challenges ?? this.challenges);
  }

  static List<PeerChallenge> _seed() => const [
    PeerChallenge(
      code: 'SOL-482',
      title: 'Rítmico en 6/8',
      authorName: 'Mateo',
      message: '¡A ver si lo sacás antes de los 2 minutos!',
      kind: ChallengeKind.rhythm,
      meterOrKeyLabel: '6/8',
      bpm: 76,
      maxListens: 5,
      timeLimitSeconds: 120,
      payloadIds: [
        'quarter*',
        'eighth',
        'eighth',
        'eighth',
        'quarter',
        'eighth',
        'quarter*',
      ],
    ),
    PeerChallenge(
      code: 'MI-219',
      title: 'Melódico en Sol Mayor',
      authorName: 'Lucía',
      message: 'Frase corta de calentamiento para el parcial.',
      kind: ChallengeKind.melodic,
      meterOrKeyLabel: 'Sol M',
      bpm: 72,
      maxListens: null,
      timeLimitSeconds: 90,
      payloadIds: ['67', '69', '71', '74'],
    ),
  ];
}
