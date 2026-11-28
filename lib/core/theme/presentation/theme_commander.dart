import 'package:flutter_commander/flutter_commander.dart';

import '../domain/repositories/theme_repository.dart';
import '../domain/usecases/load_theme_mode_usecase.dart';
import '../domain/usecases/save_theme_mode_usecase.dart';
import 'commander/commands/load_theme_command.dart';
import 'commander/commands/set_theme_mode_command.dart';
import 'commander/theme_effects.dart';
import 'commander/theme_state.dart';

export 'commander/commands/load_theme_command.dart';
export 'commander/commands/set_theme_mode_command.dart';
export 'commander/theme_effects.dart';
export 'commander/theme_intents.dart';
export 'commander/theme_state.dart';

/// Orquestador MVI explícito para el tema de apariencia (sin ternarios de toggle).
class ThemeCommander extends Commander<ThemeState, ThemeEffect> {
  ThemeCommander({required ThemeRepository repository})
    : super(const ThemeState()) {
    bind(LoadThemeCommand(LoadThemeModeUseCase(repository)));
    bind(SetThemeModeCommand(SaveThemeModeUseCase(repository)));
  }
}
