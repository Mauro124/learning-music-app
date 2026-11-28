import 'package:flutter_commander/flutter_commander.dart';

import '../../../domain/usecases/log_practice_session_usecase.dart';
import '../practice_effects.dart';
import '../practice_intents.dart';
import '../practice_state.dart';

class LogSessionCommand
    extends Command<LogSessionIntent, PracticeState, PracticeEffect> {
  const LogSessionCommand(this._useCase);

  final LogPracticeSessionUseCase _useCase;

  @override
  ExecutionPolicy get policy => ExecutionPolicy.queue;

  @override
  Future<void> execute(
    CommandScope<PracticeState, PracticeEffect> scope,
    LogSessionIntent intent,
  ) async {
    final next = await _useCase(
      scope.state.overview,
      module: intent.module,
      minutes: intent.minutes,
      accuracyPercent: intent.accuracyPercent,
    );
    scope.updateState((s) => s.copyWith(overview: next));
  }
}
