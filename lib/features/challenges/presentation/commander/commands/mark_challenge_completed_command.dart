import 'package:flutter_commander/flutter_commander.dart';

import '../../../domain/usecases/complete_challenge_usecase.dart';
import '../challenges_effects.dart';
import '../challenges_intents.dart';
import '../challenges_state.dart';

class MarkChallengeCompletedCommand
    extends
        Command<
          MarkChallengeCompletedIntent,
          ChallengesState,
          ChallengesEffect
        > {
  const MarkChallengeCompletedCommand(this._useCase);

  final CompleteChallengeUseCase _useCase;

  @override
  ExecutionPolicy get policy => ExecutionPolicy.queue;

  @override
  Future<void> execute(
    CommandScope<ChallengesState, ChallengesEffect> scope,
    MarkChallengeCompletedIntent intent,
  ) async {
    final next = await _useCase(
      scope.state.challenges,
      code: intent.code,
      accuracy: intent.accuracy,
      completedSeconds: intent.completedSeconds,
    );
    scope.updateState((s) => s.copyWith(challenges: next));
  }
}
