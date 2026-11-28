import 'package:flutter_commander/flutter_commander.dart';

import '../../../domain/usecases/save_user_name_usecase.dart';
import '../practice_effects.dart';
import '../practice_intents.dart';
import '../practice_state.dart';

class SetUserNameCommand
    extends Command<SetUserNameIntent, PracticeState, PracticeEffect> {
  const SetUserNameCommand(this._useCase);

  final SaveUserNameUseCase _useCase;

  @override
  ExecutionPolicy get policy => ExecutionPolicy.queue;

  @override
  Future<void> execute(
    CommandScope<PracticeState, PracticeEffect> scope,
    SetUserNameIntent intent,
  ) async {
    final next = await _useCase(scope.state.overview, intent.name);
    scope.updateState((s) => s.copyWith(overview: next));
  }
}
