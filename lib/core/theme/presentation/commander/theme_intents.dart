import 'package:flutter/material.dart';
import 'package:flutter_commander/flutter_commander.dart';

class LoadThemeIntent extends CommandIntent {
  const LoadThemeIntent();
}

class SetThemeModeIntent extends CommandIntent {
  const SetThemeModeIntent(this.targetMode);

  final ThemeMode targetMode;
}
