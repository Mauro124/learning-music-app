import 'package:flutter_commander/flutter_commander.dart';

import '../../../domain/usecases/load_challenges_usecase.dart';
import '../challenges_effects.dart';
import '../challenges_intents.dart';
import '../challenges_state.dart';

class LoadChallengesCommand
    extends Command<LoadChallengesIntent, ChallengesState, ChallengesEffect> {
  const LoadChallengesCommand(this._useCase);

  final LoadChallengesUseCase _useCase;

  @override
  ExecutionPolicy get policy => ExecutionPolicy.drop;

  @override
  Future<void> execute(
    CommandScope<ChallengesState, ChallengesEffect> scope,
    LoadChallengesIntent intent,
  ) async {
    final loaded = await _useCase(scope.state.challenges);
    scope.updateState((s) => s.copyWith(challenges: loaded));
  }
}
