import 'package:flutter_commander/flutter_commander.dart';

import '../../../domain/usecases/toggle_study_goal_usecase.dart';
import '../practice_effects.dart';
import '../practice_intents.dart';
import '../practice_state.dart';

class ToggleStudyGoalCommand
    extends Command<ToggleStudyGoalIntent, PracticeState, PracticeEffect> {
  const ToggleStudyGoalCommand(this._useCase);

  final ToggleStudyGoalUseCase _useCase;

  @override
  ExecutionPolicy get policy => ExecutionPolicy.queue;

  @override
  Future<void> execute(
    CommandScope<PracticeState, PracticeEffect> scope,
    ToggleStudyGoalIntent intent,
  ) async {
    final next = await _useCase(
      scope.state.overview,
      goalId: intent.goalId,
      targetCompleted: intent.targetCompleted,
    );
    scope.updateState((s) => s.copyWith(overview: next));
  }
}
