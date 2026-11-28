import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Orbe magnético central que flota arriba/abajo según cents y llena un anillo al afinar.
class MagneticPitchOrb extends StatelessWidget {
  const MagneticPitchOrb({
    super.key,
    required this.centsOffset,
    required this.isVoiced,
    required this.isInTune,
    required this.holdProgress,
    required this.justConfirmed,
    required this.inTuneColor,
    required this.outOfTuneColor,
    required this.trackColor,
    required this.detectedNoteLabel,
  });

  final double centsOffset; // -50 .. +50
  final bool isVoiced;
  final bool isInTune;
  final double holdProgress; // 0.0 .. 1.0
  final bool justConfirmed;
  final Color inTuneColor;
  final Color outOfTuneColor;
  final Color trackColor;
  final String detectedNoteLabel;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final clamped = centsOffset.clamp(-50.0, 50.0);
    final verticalOffset = isVoiced && !justConfirmed
        ? -(clamped / 50.0) * 56.0
        : 0.0;
    final orbColor = (isInTune || justConfirmed) ? inTuneColor : outOfTuneColor;

    return RepaintBoundary(
      child: SizedBox(
        height: 220,
        width: double.infinity,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Container(
              height: 44,
              width: 220,
              decoration: BoxDecoration(
                color: inTuneColor.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: inTuneColor.withValues(alpha: 0.35)),
              ),
            ),
            SizedBox(
              width: 136,
              height: 136,
              child: CustomPaint(
                painter: _HoldRingPainter(
                  progress: justConfirmed ? 1.0 : holdProgress,
                  trackColor: trackColor,
                  activeColor: inTuneColor,
                ),
              ),
            ),
            AnimatedContainer(
              duration: const Duration(milliseconds: 110),
              curve: Curves.easeOut,
              transform: Matrix4.translationValues(0, verticalOffset, 0),
              width: 88,
              height: 88,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: justConfirmed
                    ? inTuneColor
                    : (isVoiced
                          ? orbColor.withValues(alpha: 0.22)
                          : trackColor.withValues(alpha: 0.4)),
                border: Border.all(
                  color: (isVoiced || justConfirmed) ? orbColor : trackColor,
                  width: 3,
                ),
              ),
              child: Center(
                child: justConfirmed
                    ? const Icon(
                        Icons.check_rounded,
                        color: Colors.white,
                        size: 40,
                      )
                    : Text(
                        isVoiced ? detectedNoteLabel : '—',
                        style: textTheme.titleLarge?.copyWith(
                          color: isVoiced ? orbColor : null,
                        ),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HoldRingPainter extends CustomPainter {
  const _HoldRingPainter({
    required this.progress,
    required this.trackColor,
    required this.activeColor,
  });

  final double progress;
  final Color trackColor;
  final Color activeColor;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = math.min(size.width, size.height) / 2 - 4;
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = trackColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5,
    );
    if (progress > 0) {
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        -math.pi / 2,
        2 * math.pi * progress.clamp(0.0, 1.0),
        false,
        Paint()
          ..color = activeColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = 6
          ..strokeCap = StrokeCap.round,
      );
    }
  }

  @override
  bool shouldRepaint(_HoldRingPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.activeColor != activeColor;
  }
}

/// Río de Entonación que desplaza el historial de cents en tiempo real.
class PitchRibbonView extends StatelessWidget {
  const PitchRibbonView({
    super.key,
    required this.historyCents,
    required this.toleranceCents,
    required this.inTuneColor,
    required this.lineColor,
    required this.gridColor,
  });

  final List<double?> historyCents;
  final double toleranceCents;
  final Color inTuneColor;
  final Color lineColor;
  final Color gridColor;

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: SizedBox(
        height: 220,
        width: double.infinity,
        child: CustomPaint(
          painter: _PitchRibbonPainter(
            historyCents: historyCents,
            toleranceCents: toleranceCents,
            inTuneColor: inTuneColor,
            lineColor: lineColor,
            gridColor: gridColor,
          ),
        ),
      ),
    );
  }
}

class _PitchRibbonPainter extends CustomPainter {
  const _PitchRibbonPainter({
    required this.historyCents,
    required this.toleranceCents,
    required this.inTuneColor,
    required this.lineColor,
    required this.gridColor,
  });

  final List<double?> historyCents;
  final double toleranceCents;
  final Color inTuneColor;
  final Color lineColor;
  final Color gridColor;

  @override
  void paint(Canvas canvas, Size size) {
    final midY = size.height / 2;
    final bandHalf = (toleranceCents / 50.0) * (size.height * 0.42);

    canvas.drawRect(
      Rect.fromLTRB(0, midY - bandHalf, size.width, midY + bandHalf),
      Paint()..color = inTuneColor.withValues(alpha: 0.14),
    );

    canvas.drawLine(
      Offset(0, midY),
      Offset(size.width, midY),
      Paint()
        ..color = inTuneColor.withValues(alpha: 0.55)
        ..strokeWidth = 1.5,
    );

    if (historyCents.isEmpty) return;

    final path = Path();
    var hasStarted = false;
    final stepX = size.width / math.max(1, historyCents.length - 1);

    for (var i = 0; i < historyCents.length; i++) {
      final c = historyCents[i];
      if (c == null) {
        hasStarted = false;
        continue;
      }
      final x = i * stepX;
      final clamped = c.clamp(-50.0, 50.0);
      final y = midY - (clamped / 50.0) * (size.height * 0.42);
      if (!hasStarted) {
        path.moveTo(x, y);
        hasStarted = true;
      } else {
        path.lineTo(x, y);
      }
    }

    canvas.drawPath(
      path,
      Paint()
        ..color = lineColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.5
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_PitchRibbonPainter oldDelegate) {
    return oldDelegate.historyCents != historyCents ||
        oldDelegate.toleranceCents != toleranceCents;
  }
}
