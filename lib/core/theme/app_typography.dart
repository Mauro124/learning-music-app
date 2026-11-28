import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

abstract final class AppTypography {
  static TextTheme buildTextTheme(Color primaryInk, Color secondaryInk) {
    final displayBase = GoogleFonts.plusJakartaSansTextTheme();
    final bodyBase = GoogleFonts.dmSansTextTheme();

    return TextTheme(
      displayLarge: displayBase.displayLarge?.copyWith(
        color: primaryInk,
        fontSize: 38,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.8,
      ),
      displayMedium: displayBase.displayMedium?.copyWith(
        color: primaryInk,
        fontSize: 32,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.6,
      ),
      displaySmall: displayBase.displaySmall?.copyWith(
        color: primaryInk,
        fontSize: 28,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.5,
      ),
      headlineLarge: displayBase.headlineLarge?.copyWith(
        color: primaryInk,
        fontSize: 24,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.4,
      ),
      headlineMedium: displayBase.headlineMedium?.copyWith(
        color: primaryInk,
        fontSize: 21,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.3,
      ),
      titleLarge: displayBase.titleLarge?.copyWith(
        color: primaryInk,
        fontSize: 18,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.2,
      ),
      titleMedium: displayBase.titleMedium?.copyWith(
        color: primaryInk,
        fontSize: 15.5,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.1,
      ),
      bodyLarge: bodyBase.bodyLarge?.copyWith(
        color: primaryInk,
        fontSize: 15,
        fontWeight: FontWeight.w400,
        height: 1.4,
      ),
      bodyMedium: bodyBase.bodyMedium?.copyWith(
        color: secondaryInk,
        fontSize: 13.5,
        fontWeight: FontWeight.w400,
        height: 1.4,
      ),
      bodySmall: bodyBase.bodySmall?.copyWith(
        color: secondaryInk,
        fontSize: 12,
        fontWeight: FontWeight.w400,
      ),
      labelLarge: bodyBase.labelLarge?.copyWith(
        color: primaryInk,
        fontSize: 13.5,
        fontWeight: FontWeight.w600,
      ),
      labelMedium: bodyBase.labelMedium?.copyWith(
        color: secondaryInk,
        fontSize: 12,
        fontWeight: FontWeight.w500,
      ),
    );
  }

  /// Aplica figuras tabulares para BPM, cents, tiempos y estadísticas.
  static TextStyle tabular(TextStyle base) {
    return base.copyWith(fontFeatures: const [FontFeature.tabularFigures()]);
  }
}
