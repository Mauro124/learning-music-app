import 'package:flutter/material.dart';

/// Contrato de repositorio para persistir la preferencia visual de la app.
abstract interface class ThemeRepository {
  Future<ThemeMode> loadThemeMode();
  Future<void> saveThemeMode(ThemeMode mode);
}
