import 'package:flutter/material.dart';

import '../domain/music_module.dart';

/// Paleta Warm Organic Light-First con modo oscuro en carbón cálido.
abstract final class AppPalette {
  // Light Mode
  static const Color lightCanvas = Color(0xFFFAF8F5);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightSurfaceMuted = Color(0xFFF2EFE9);
  static const Color lightInkPrimary = Color(0xFF1E2025);
  static const Color lightInkSecondary = Color(0xFF6B6E75);
  static const Color lightBorder = Color(0xFFE8E3DA);

  // Dark Mode (carbón cálido, sin azul neón)
  static const Color darkCanvas = Color(0xFF161513);
  static const Color darkSurface = Color(0xFF22201D);
  static const Color darkSurfaceMuted = Color(0xFF2C2925);
  static const Color darkInkPrimary = Color(0xFFF5F2EC);
  static const Color darkInkSecondary = Color(0xFFA6A29A);
  static const Color darkBorder = Color(0xFF35312C);

  // Acentos Pastel Orgánicos por Módulo
  static const Color terracottaAccent = Color(0xFFE88D67);
  static const Color terracottaLightTint = Color(0xFFFDF1EB);
  static const Color terracottaDarkTint = Color(0xFF33241E);

  static const Color sageAccent = Color(0xFF6B9E78);
  static const Color sageLightTint = Color(0xFFEEF6F0);
  static const Color sageDarkTint = Color(0xFF1E2B22);

  static const Color lavenderAccent = Color(0xFF8E7CC3);
  static const Color lavenderLightTint = Color(0xFFF3F0FA);
  static const Color lavenderDarkTint = Color(0xFF262233);

  static const Color amberAccent = Color(0xFFE6B34B);
  static const Color amberLightTint = Color(0xFFFCF6E8);
  static const Color amberDarkTint = Color(0xFF332B1C);

  static const Color skyAccent = Color(0xFF5C9EAD);
  static const Color skyLightTint = Color(0xFFEDF6F8);
  static const Color skyDarkTint = Color(0xFF1D2B2F);

  static const Color coralAccent = Color(0xFFD9787E);
  static const Color coralLightTint = Color(0xFFFCF0F1);
  static const Color coralDarkTint = Color(0xFF322022);

  static const Color tealAccent = Color(0xFF5B9A94);
  static const Color tealLightTint = Color(0xFFEDF6F5);
  static const Color tealDarkTint = Color(0xFF1D2B2A);

  static const Color indigoAccent = Color(0xFF6E85B7);
  static const Color indigoLightTint = Color(0xFFEFF2F8);
  static const Color indigoDarkTint = Color(0xFF212633);
}

@immutable
class ModuleColorPair {
  const ModuleColorPair({required this.accent, required this.surface});

  final Color accent;
  final Color surface;
}

@immutable
class AppColorTokens extends ThemeExtension<AppColorTokens> {
  const AppColorTokens({
    required this.canvas,
    required this.surface,
    required this.surfaceMuted,
    required this.inkPrimary,
    required this.inkSecondary,
    required this.border,
    required this.rhythmAndMetronome,
    required this.melodic,
    required this.intonationAndScales,
    required this.intervalsAndChords,
    required this.challenges,
  });

  final Color canvas;
  final Color surface;
  final Color surfaceMuted;
  final Color inkPrimary;
  final Color inkSecondary;
  final Color border;
  final ModuleColorPair rhythmAndMetronome;
  final ModuleColorPair melodic;
  final ModuleColorPair intonationAndScales;
  final ModuleColorPair intervalsAndChords;
  final ModuleColorPair challenges;

  static const AppColorTokens light = AppColorTokens(
    canvas: AppPalette.lightCanvas,
    surface: AppPalette.lightSurface,
    surfaceMuted: AppPalette.lightSurfaceMuted,
    inkPrimary: AppPalette.lightInkPrimary,
    inkSecondary: AppPalette.lightInkSecondary,
    border: AppPalette.lightBorder,
    rhythmAndMetronome: ModuleColorPair(
      accent: AppPalette.terracottaAccent,
      surface: AppPalette.terracottaLightTint,
    ),
    melodic: ModuleColorPair(
      accent: AppPalette.sageAccent,
      surface: AppPalette.sageLightTint,
    ),
    intonationAndScales: ModuleColorPair(
      accent: AppPalette.lavenderAccent,
      surface: AppPalette.lavenderLightTint,
    ),
    intervalsAndChords: ModuleColorPair(
      accent: AppPalette.amberAccent,
      surface: AppPalette.amberLightTint,
    ),
    challenges: ModuleColorPair(
      accent: AppPalette.skyAccent,
      surface: AppPalette.skyLightTint,
    ),
  );

  static const AppColorTokens dark = AppColorTokens(
    canvas: AppPalette.darkCanvas,
    surface: AppPalette.darkSurface,
    surfaceMuted: AppPalette.darkSurfaceMuted,
    inkPrimary: AppPalette.darkInkPrimary,
    inkSecondary: AppPalette.darkInkSecondary,
    border: AppPalette.darkBorder,
    rhythmAndMetronome: ModuleColorPair(
      accent: AppPalette.terracottaAccent,
      surface: AppPalette.terracottaDarkTint,
    ),
    melodic: ModuleColorPair(
      accent: AppPalette.sageAccent,
      surface: AppPalette.sageDarkTint,
    ),
    intonationAndScales: ModuleColorPair(
      accent: AppPalette.lavenderAccent,
      surface: AppPalette.lavenderDarkTint,
    ),
    intervalsAndChords: ModuleColorPair(
      accent: AppPalette.amberAccent,
      surface: AppPalette.amberDarkTint,
    ),
    challenges: ModuleColorPair(
      accent: AppPalette.skyAccent,
      surface: AppPalette.skyDarkTint,
    ),
  );

  ModuleColorPair forModule(MusicModule module) {
    final isDark = canvas == AppPalette.darkCanvas;
    return switch (module) {
      MusicModule.metronome => rhythmAndMetronome,
      MusicModule.rhythm => ModuleColorPair(
        accent: AppPalette.coralAccent,
        surface: isDark ? AppPalette.coralDarkTint : AppPalette.coralLightTint,
      ),
      MusicModule.melodic => melodic,
      MusicModule.intonation => intonationAndScales,
      MusicModule.scales => ModuleColorPair(
        accent: AppPalette.tealAccent,
        surface: isDark ? AppPalette.tealDarkTint : AppPalette.tealLightTint,
      ),
      MusicModule.intervals => intervalsAndChords,
      MusicModule.chords => ModuleColorPair(
        accent: AppPalette.indigoAccent,
        surface: isDark
            ? AppPalette.indigoDarkTint
            : AppPalette.indigoLightTint,
      ),
      MusicModule.challenges => challenges,
    };
  }

  @override
  AppColorTokens copyWith({
    Color? canvas,
    Color? surface,
    Color? surfaceMuted,
    Color? inkPrimary,
    Color? inkSecondary,
    Color? border,
    ModuleColorPair? rhythmAndMetronome,
    ModuleColorPair? melodic,
    ModuleColorPair? intonationAndScales,
    ModuleColorPair? intervalsAndChords,
    ModuleColorPair? challenges,
  }) {
    return AppColorTokens(
      canvas: canvas ?? this.canvas,
      surface: surface ?? this.surface,
      surfaceMuted: surfaceMuted ?? this.surfaceMuted,
      inkPrimary: inkPrimary ?? this.inkPrimary,
      inkSecondary: inkSecondary ?? this.inkSecondary,
      border: border ?? this.border,
      rhythmAndMetronome: rhythmAndMetronome ?? this.rhythmAndMetronome,
      melodic: melodic ?? this.melodic,
      intonationAndScales: intonationAndScales ?? this.intonationAndScales,
      intervalsAndChords: intervalsAndChords ?? this.intervalsAndChords,
      challenges: challenges ?? this.challenges,
    );
  }

  @override
  AppColorTokens lerp(ThemeExtension<AppColorTokens>? other, double t) {
    if (other is! AppColorTokens) return this;
    return AppColorTokens(
      canvas: Color.lerp(canvas, other.canvas, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      surfaceMuted: Color.lerp(surfaceMuted, other.surfaceMuted, t)!,
      inkPrimary: Color.lerp(inkPrimary, other.inkPrimary, t)!,
      inkSecondary: Color.lerp(inkSecondary, other.inkSecondary, t)!,
      border: Color.lerp(border, other.border, t)!,
      rhythmAndMetronome: ModuleColorPair(
        accent: Color.lerp(
          rhythmAndMetronome.accent,
          other.rhythmAndMetronome.accent,
          t,
        )!,
        surface: Color.lerp(
          rhythmAndMetronome.surface,
          other.rhythmAndMetronome.surface,
          t,
        )!,
      ),
      melodic: ModuleColorPair(
        accent: Color.lerp(melodic.accent, other.melodic.accent, t)!,
        surface: Color.lerp(melodic.surface, other.melodic.surface, t)!,
      ),
      intonationAndScales: ModuleColorPair(
        accent: Color.lerp(
          intonationAndScales.accent,
          other.intonationAndScales.accent,
          t,
        )!,
        surface: Color.lerp(
          intonationAndScales.surface,
          other.intonationAndScales.surface,
          t,
        )!,
      ),
      intervalsAndChords: ModuleColorPair(
        accent: Color.lerp(
          intervalsAndChords.accent,
          other.intervalsAndChords.accent,
          t,
        )!,
        surface: Color.lerp(
          intervalsAndChords.surface,
          other.intervalsAndChords.surface,
          t,
        )!,
      ),
      challenges: ModuleColorPair(
        accent: Color.lerp(challenges.accent, other.challenges.accent, t)!,
        surface: Color.lerp(challenges.surface, other.challenges.surface, t)!,
      ),
    );
  }
}

extension AppColorsBuildContext on BuildContext {
  AppColorTokens get appColors =>
      Theme.of(this).extension<AppColorTokens>() ?? AppColorTokens.light;
}
