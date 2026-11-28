import 'package:meta/meta.dart';

import '../../domain/entities/peer_challenge.dart';

@immutable
class ChallengesState {
  const ChallengesState({required this.challenges});

  factory ChallengesState.initial() => const ChallengesState(challenges: []);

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
}
