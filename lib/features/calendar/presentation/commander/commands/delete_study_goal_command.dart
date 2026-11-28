import 'package:flutter_commander/flutter_commander.dart';

import '../../../domain/usecases/delete_study_goal_usecase.dart';
import '../practice_effects.dart';
import '../practice_intents.dart';
import '../practice_state.dart';

class DeleteStudyGoalCommand
    extends Command<DeleteStudyGoalIntent, PracticeState, PracticeEffect> {
  const DeleteStudyGoalCommand(this._useCase);

  final DeleteStudyGoalUseCase _useCase;

  @override
  ExecutionPolicy get policy => ExecutionPolicy.queue;

  @override
  Future<void> execute(
    CommandScope<PracticeState, PracticeEffect> scope,
    DeleteStudyGoalIntent intent,
  ) async {
    final next = await _useCase(scope.state.overview, goal: intent.goal);
    scope.updateState((s) => s.copyWith(overview: next));
  }
}
