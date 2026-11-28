import 'package:flutter_commander/flutter_commander.dart';

import '../../../domain/usecases/increment_challenge_listen_usecase.dart';
import '../challenges_effects.dart';
import '../challenges_intents.dart';
import '../challenges_state.dart';

class IncrementChallengeListenCommand
    extends
        Command<
          IncrementChallengeListenIntent,
          ChallengesState,
          ChallengesEffect
        > {
  const IncrementChallengeListenCommand(this._useCase);

  final IncrementChallengeListenUseCase _useCase;

  @override
  ExecutionPolicy get policy => ExecutionPolicy.queue;

  @override
  Future<void> execute(
    CommandScope<ChallengesState, ChallengesEffect> scope,
    IncrementChallengeListenIntent intent,
  ) async {
    final next = await _useCase(scope.state.challenges, intent.code);
    scope.updateState((s) => s.copyWith(challenges: next));
  }
}
