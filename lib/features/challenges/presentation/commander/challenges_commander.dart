import 'package:flutter_commander/flutter_commander.dart';

import '../../domain/entities/peer_challenge.dart';
import '../../domain/repositories/challenges_repository.dart';
import '../../domain/usecases/challenges_usecases.dart';
import 'challenges_effects.dart';
import 'challenges_state.dart';
import 'commands/add_or_update_challenge_command.dart';
import 'commands/increment_challenge_listen_command.dart';
import 'commands/load_challenges_command.dart';
import 'commands/mark_challenge_completed_command.dart';

export 'challenges_effects.dart';
export 'challenges_intents.dart';
export 'challenges_state.dart';
export 'commands/add_or_update_challenge_command.dart';
export 'commands/increment_challenge_listen_command.dart';
export 'commands/load_challenges_command.dart';
export 'commands/mark_challenge_completed_command.dart';

/// Orquestador MVI con comandos atómicos para desafíos entre compañeros.
class ChallengesCommander extends Commander<ChallengesState, ChallengesEffect> {
  ChallengesCommander({required ChallengesRepository repository})
    : super(ChallengesState.initial()) {
    bind(LoadChallengesCommand(LoadChallengesUseCase(repository)));
    bind(AddOrUpdateChallengeCommand(SaveChallengeUseCase(repository)));
    bind(
      IncrementChallengeListenCommand(
        IncrementChallengeListenUseCase(repository),
      ),
    );
    bind(MarkChallengeCompletedCommand(CompleteChallengeUseCase(repository)));
  }

  PeerChallenge? findByCode(String code) => state.findByCode(code);
}
