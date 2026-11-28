import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/music/music_theory.dart';
import '../../../../core/theme/app_colors.dart';

/// Selector interactivo de tonalidad mediante Círculo de Quintas
/// (anillo exterior: mayores; anillo interior: relativas menores).
class CircleOfFifthsPicker extends StatelessWidget {
  const CircleOfFifthsPicker({
    super.key,
    required this.selectedKey,
    required this.onKeySelected,
    required this.accentColor,
    this.size = 276,
  });

  final MusicalKey selectedKey;
  final ValueChanged<MusicalKey> onKeySelected;
  final Color accentColor;
  final double size;

  static const List<MusicalKey> _majorRing = <MusicalKey>[
    MusicalKey.cMajor,
    MusicalKey.gMajor,
    MusicalKey.dMajor,
    MusicalKey.aMajor,
    MusicalKey.eMajor,
    MusicalKey.bMajor,
    MusicalKey.fSharpMajor,
    MusicalKey.dbMajor,
    MusicalKey.abMajor,
    MusicalKey.ebMajor,
    MusicalKey.bbMajor,
    MusicalKey.fMajor,
  ];

  static const List<MusicalKey> _minorRing = <MusicalKey>[
    MusicalKey.aMinor,
    MusicalKey.eMinor,
    MusicalKey.bMinor,
    MusicalKey.fSharpMinor,
    MusicalKey.cSharpMinor,
    MusicalKey.gSharpMinor,
    MusicalKey.ebMinor,
    MusicalKey.bbMinor,
    MusicalKey.fMinor,
    MusicalKey.cMinor,
    MusicalKey.gMinor,
    MusicalKey.dMinor,
  ];

  int get _selectedSectorIndex {
    final mIdx = _majorRing.indexOf(selectedKey);
    if (mIdx != -1) return mIdx;
    return _minorRing.indexOf(selectedKey);
  }

  void _handleTap(Offset localPosition) {
    final center = Offset(size / 2, size / 2);
    final delta = localPosition - center;
    final dist = delta.distance;
    final r = size / 2;

    if (dist < r * 0.28 || dist > r) return;

    // Ángulo desde las 12 en punto, sentido horario
    var angle = math.atan2(delta.dy, delta.dx) + math.pi / 2 + (math.pi / 12);
    while (angle < 0) {
      angle += 2 * math.pi;
    }
    while (angle >= 2 * math.pi) {
      angle -= 2 * math.pi;
    }
    final sector = (angle / (2 * math.pi) * 12).floor().clamp(0, 11);
    final picked = dist >= r * 0.62 ? _majorRing[sector] : _minorRing[sector];

    HapticFeedback.lightImpact();
    onKeySelected(picked);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return SizedBox(
      width: size,
      height: size,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (details) => _handleTap(details.localPosition),
        child: RepaintBoundary(
          child: CustomPaint(
            painter: _CircleOfFifthsPainter(
              selectedKey: selectedKey,
              selectedSector: _selectedSectorIndex,
              accentColor: accentColor,
              surfaceColor: colors.surface,
              mutedColor: colors.surfaceMuted,
              borderColor: colors.border,
              inkPrimary: colors.inkPrimary,
              inkSecondary: colors.inkSecondary,
            ),
          ),
        ),
      ),
    );
  }
}

class _CircleOfFifthsPainter extends CustomPainter {
  const _CircleOfFifthsPainter({
    required this.selectedKey,
    required this.selectedSector,
    required this.accentColor,
    required this.surfaceColor,
    required this.mutedColor,
    required this.borderColor,
    required this.inkPrimary,
    required this.inkSecondary,
  });

  final MusicalKey selectedKey;
  final int selectedSector;
  final Color accentColor;
  final Color surfaceColor;
  final Color mutedColor;
  final Color borderColor;
  final Color inkPrimary;
  final Color inkSecondary;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final r = size.width / 2;
    final outerR = r - 2;
    final midR = r * 0.63;
    final innerR = r * 0.29;
    const sweep = (2 * math.pi) / 12;

    for (var i = 0; i < 12; i++) {
      final startAngle = -math.pi / 2 - sweep / 2 + i * sweep;
      final isSelectedSector = i == selectedSector;
      final isMajorSelected = isSelectedSector && !selectedKey.isMinor;
      final isMinorSelected = isSelectedSector && selectedKey.isMinor;

      _drawSector(
        canvas,
        center: center,
        innerRadius: midR,
        outerRadius: outerR,
        startAngle: startAngle,
        sweepAngle: sweep,
        fillColor: isMajorSelected
            ? accentColor
            : (isSelectedSector
                  ? accentColor.withValues(alpha: 0.16)
                  : surfaceColor),
        label: CircleOfFifthsPicker._majorRing[i].label,
        textColor: isMajorSelected ? Colors.white : inkPrimary,
        fontSize: 11.0,
        bold: isMajorSelected,
      );

      _drawSector(
        canvas,
        center: center,
        innerRadius: innerR,
        outerRadius: midR,
        startAngle: startAngle,
        sweepAngle: sweep,
        fillColor: isMinorSelected
            ? accentColor
            : (isSelectedSector
                  ? accentColor.withValues(alpha: 0.16)
                  : mutedColor),
        label: CircleOfFifthsPicker._minorRing[i].label,
        textColor: isMinorSelected ? Colors.white : inkSecondary,
        fontSize: 9.5,
        bold: isMinorSelected,
      );
    }

    canvas.drawCircle(center, innerR, Paint()..color = surfaceColor);
    canvas.drawCircle(
      center,
      innerR,
      Paint()
        ..color = borderColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );

    final centerTp = TextPainter(
      text: TextSpan(
        text: selectedKey.label,
        style: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w800,
          color: accentColor,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    centerTp.paint(
      canvas,
      Offset(center.dx - centerTp.width / 2, center.dy - centerTp.height / 2),
    );
  }

  void _drawSector(
    Canvas canvas, {
    required Offset center,
    required double innerRadius,
    required double outerRadius,
    required double startAngle,
    required double sweepAngle,
    required Color fillColor,
    required String label,
    required Color textColor,
    required double fontSize,
    required bool bold,
  }) {
    final path = Path()
      ..arcTo(
        Rect.fromCircle(center: center, radius: outerRadius),
        startAngle,
        sweepAngle,
        true,
      )
      ..arcTo(
        Rect.fromCircle(center: center, radius: innerRadius),
        startAngle + sweepAngle,
        -sweepAngle,
        false,
      )
      ..close();

    canvas.drawPath(path, Paint()..color = fillColor);
    canvas.drawPath(
      path,
      Paint()
        ..color = borderColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0,
    );

    final midAngle = startAngle + sweepAngle / 2;
    final labelR = (innerRadius + outerRadius) / 2;
    final lx = center.dx + math.cos(midAngle) * labelR;
    final ly = center.dy + math.sin(midAngle) * labelR;

    final tp = TextPainter(
      text: TextSpan(
        text: label,
        style: TextStyle(
          fontSize: fontSize,
          fontWeight: bold ? FontWeight.w800 : FontWeight.w600,
          color: textColor,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, Offset(lx - tp.width / 2, ly - tp.height / 2));
  }

  @override
  bool shouldRepaint(_CircleOfFifthsPainter oldDelegate) {
    return oldDelegate.selectedKey != selectedKey ||
        oldDelegate.accentColor != accentColor;
  }
}
