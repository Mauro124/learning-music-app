import 'package:flutter/material.dart';

@immutable
class ThemeState {
  const ThemeState({this.themeMode = ThemeMode.light});

  final ThemeMode themeMode;

  ThemeState copyWith({ThemeMode? themeMode}) {
    return ThemeState(themeMode: themeMode ?? this.themeMode);
  }
}
