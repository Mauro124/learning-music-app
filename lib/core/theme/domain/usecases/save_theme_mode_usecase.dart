import 'package:flutter/material.dart';

import '../repositories/theme_repository.dart';

class SaveThemeModeUseCase {
  const SaveThemeModeUseCase(this._repository);

  final ThemeRepository _repository;

  Future<void> call(ThemeMode targetMode) {
    return _repository.saveThemeMode(targetMode);
  }
}
