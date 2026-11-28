import 'package:flutter_commander/flutter_commander.dart';

import '../../../domain/usecases/save_challenge_usecase.dart';
import '../challenges_effects.dart';
import '../challenges_intents.dart';
import '../challenges_state.dart';

class AddOrUpdateChallengeCommand
    extends
        Command<AddOrUpdateChallengeIntent, ChallengesState, ChallengesEffect> {
  const AddOrUpdateChallengeCommand(this._useCase);

  final SaveChallengeUseCase _useCase;

  @override
  ExecutionPolicy get policy => ExecutionPolicy.queue;

  @override
  Future<void> execute(
    CommandScope<ChallengesState, ChallengesEffect> scope,
    AddOrUpdateChallengeIntent intent,
  ) async {
    final next = await _useCase(scope.state.challenges, intent.challenge);
    scope.updateState((s) => s.copyWith(challenges: next));
  }
}
