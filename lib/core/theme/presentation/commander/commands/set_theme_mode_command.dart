import 'package:flutter_commander/flutter_commander.dart';

import '../../../domain/usecases/save_theme_mode_usecase.dart';
import '../theme_effects.dart';
import '../theme_intents.dart';
import '../theme_state.dart';

class SetThemeModeCommand
    extends Command<SetThemeModeIntent, ThemeState, ThemeEffect> {
  const SetThemeModeCommand(this._useCase);

  final SaveThemeModeUseCase _useCase;

  @override
  ExecutionPolicy get policy => ExecutionPolicy.restart;

  @override
  Future<void> execute(
    CommandScope<ThemeState, ThemeEffect> scope,
    SetThemeModeIntent intent,
  ) async {
    if (scope.state.themeMode == intent.targetMode) return;
    scope.updateState((s) => s.copyWith(themeMode: intent.targetMode));
    await _useCase(intent.targetMode);
  }
}
