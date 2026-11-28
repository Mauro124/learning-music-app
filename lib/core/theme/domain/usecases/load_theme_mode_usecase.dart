import 'package:flutter/material.dart';

import '../repositories/theme_repository.dart';

class LoadThemeModeUseCase {
  const LoadThemeModeUseCase(this._repository);

  final ThemeRepository _repository;

  Future<ThemeMode> call() {
    return _repository.loadThemeMode();
  }
}
