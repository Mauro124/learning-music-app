import 'package:flutter_commander/flutter_commander.dart';

import '../../../domain/usecases/add_study_goal_usecase.dart';
import '../practice_effects.dart';
import '../practice_intents.dart';
import '../practice_state.dart';

class AddStudyGoalCommand
    extends Command<AddStudyGoalIntent, PracticeState, PracticeEffect> {
  const AddStudyGoalCommand(this._useCase);

  final AddStudyGoalUseCase _useCase;

  @override
  ExecutionPolicy get policy => ExecutionPolicy.queue;

  @override
  Future<void> execute(
    CommandScope<PracticeState, PracticeEffect> scope,
    AddStudyGoalIntent intent,
  ) async {
    final next = await _useCase(
      scope.state.overview,
      title: intent.title,
      date: intent.date,
      reminderTime: intent.reminderTime,
      reminderDateTime: intent.reminderDateTime,
    );
    scope.updateState((s) => s.copyWith(overview: next));
  }
}
