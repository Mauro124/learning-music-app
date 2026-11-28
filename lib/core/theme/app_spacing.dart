import 'package:flutter/material.dart';

abstract final class AppSpacing {
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 16;
  static const double lg = 24;
  static const double xl = 32;
}

abstract final class AppRadius {
  static const double card = 24;
  static const double sheet = 32;
  static const double pill = 999;
}

abstract final class AppShadows {
  static List<BoxShadow> card(Brightness brightness) {
    final alpha = brightness == Brightness.light ? 0.05 : 0.22;
    return [
      BoxShadow(
        color: const Color(0xFF1E2025).withValues(alpha: alpha),
        blurRadius: 20,
        offset: const Offset(0, 8),
      ),
    ];
  }

  static List<BoxShadow> floatingNav(Brightness brightness) {
    final alpha = brightness == Brightness.light ? 0.10 : 0.35;
    return [
      BoxShadow(
        color: const Color(0xFF1E2025).withValues(alpha: alpha),
        blurRadius: 28,
        offset: const Offset(0, 12),
      ),
    ];
  }
}
