import 'package:flutter_commander/flutter_commander.dart';

import '../../../domain/usecases/load_theme_mode_usecase.dart';
import '../theme_effects.dart';
import '../theme_intents.dart';
import '../theme_state.dart';

class LoadThemeCommand
    extends Command<LoadThemeIntent, ThemeState, ThemeEffect> {
  const LoadThemeCommand(this._useCase);

  final LoadThemeModeUseCase _useCase;

  @override
  ExecutionPolicy get policy => ExecutionPolicy.drop;

  @override
  Future<void> execute(
    CommandScope<ThemeState, ThemeEffect> scope,
    LoadThemeIntent intent,
  ) async {
    final loaded = await _useCase();
    scope.updateState((s) => s.copyWith(themeMode: loaded));
  }
}
