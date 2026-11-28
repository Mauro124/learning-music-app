import 'package:flutter_commander/flutter_commander.dart';

import '../../domain/entities/peer_challenge.dart';

class LoadChallengesIntent extends CommandIntent {
  const LoadChallengesIntent();
}

class AddOrUpdateChallengeIntent extends CommandIntent {
  const AddOrUpdateChallengeIntent(this.challenge);

  final PeerChallenge challenge;
}

class IncrementChallengeListenIntent extends CommandIntent {
  const IncrementChallengeListenIntent(this.code);

  final String code;
}

class MarkChallengeCompletedIntent extends CommandIntent {
  const MarkChallengeCompletedIntent({
    required this.code,
    required this.accuracy,
    required this.completedSeconds,
  });

  final String code;
  final int accuracy;
  final int completedSeconds;
}
