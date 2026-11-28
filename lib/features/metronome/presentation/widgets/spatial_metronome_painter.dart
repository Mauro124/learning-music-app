import 'package:flutter/material.dart';

import '../../../../core/music/music_theory.dart';
export '../../../../core/music/music_theory.dart' show MeterSignature;

/// Widget de marcación espacial de director (2, 3 y 4 tiempos).
class SpatialMetronomeCanvas extends StatelessWidget {
  const SpatialMetronomeCanvas({
    super.key,
    required this.meter,
    required this.currentBeat,
    required this.beatProgress,
    required this.currentSubdivision,
    required this.isPlaying,
    required this.accentColor,
    required this.trackColor,
    required this.inkColor,
    this.showTernaryDots = true,
    this.height = 220,
  });

  final MeterSignature meter;
  final int currentBeat;
  final double beatProgress;
  final int currentSubdivision;
  final bool isPlaying;
  final Color accentColor;
  final Color trackColor;
  final Color inkColor;
  final bool showTernaryDots;
  final double height;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      width: double.infinity,
      child: CustomPaint(
        painter: SpatialMetronomePainter(
          meter: meter,
          currentBeat: currentBeat,
          beatProgress: beatProgress,
          currentSubdivision: currentSubdivision,
          isPlaying: isPlaying,
          accentColor: accentColor,
          trackColor: trackColor,
          inkColor: inkColor,
          showTernaryDots: showTernaryDots,
        ),
      ),
    );
  }
}

class SpatialMetronomePainter extends CustomPainter {
  const SpatialMetronomePainter({
    required this.meter,
    required this.currentBeat,
    required this.beatProgress,
    required this.currentSubdivision,
    required this.isPlaying,
    required this.accentColor,
    required this.trackColor,
    required this.inkColor,
    this.showTernaryDots = true,
  });

  final MeterSignature meter;
  final int currentBeat;
  final double beatProgress;
  final int currentSubdivision;
  final bool isPlaying;
  final Color accentColor;
  final Color trackColor;
  final Color inkColor;
  final bool showTernaryDots;

  List<Offset> _ictusPoints(Size size) {
    final w = size.width;
    final h = size.height;
    final top = h * 0.16;
    final bottom = h * 0.74;
    final midY = h * 0.50;
    final centerX = w * 0.50;

    return switch (meter.beatsPerBar) {
      2 => [
        Offset(centerX - w * 0.06, bottom),
        Offset(centerX + w * 0.12, top + 12),
      ],
      3 => [
        Offset(centerX, bottom),
        Offset(w * 0.78, midY + 12),
        Offset(centerX, top),
      ],
      _ => [
        Offset(centerX, bottom),
        Offset(w * 0.20, midY),
        Offset(w * 0.80, midY),
        Offset(centerX, top),
      ],
    };
  }

  Offset _quadraticBezier(Offset p0, Offset p1, Offset p2, double t) {
    final u = 1.0 - t;
    return Offset(
      u * u * p0.dx + 2 * u * t * p1.dx + t * t * p2.dx,
      u * u * p0.dy + 2 * u * t * p1.dy + t * t * p2.dy,
    );
  }

  Offset _controlPoint(Offset a, Offset b, Size size, int beatIndex) {
    final mid = Offset((a.dx + b.dx) / 2, (a.dy + b.dy) / 2);
    final dip = (beatIndex % 2 == 0) ? -size.height * 0.14 : size.height * 0.10;
    return Offset(mid.dx, (mid.dy + dip).clamp(12.0, size.height * 0.85));
  }

  @override
  void paint(Canvas canvas, Size size) {
    final points = _ictusPoints(size);
    final n = points.length;

    final pathPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.5
      ..strokeCap = StrokeCap.round;

    final fullPath = Path()..moveTo(points[0].dx, points[0].dy);
    for (var i = 0; i < n; i++) {
      final from = points[i];
      final to = points[(i + 1) % n];
      final ctrl = _controlPoint(from, to, size, i);
      fullPath.quadraticBezierTo(ctrl.dx, ctrl.dy, to.dx, to.dy);
    }
    canvas.drawPath(fullPath, pathPaint);

    for (var i = 0; i < n; i++) {
      final pt = points[i];
      final isActive = isPlaying && i == currentBeat;
      final dotPaint = Paint()
        ..color = isActive ? accentColor : trackColor.withValues(alpha: 0.9);
      canvas.drawCircle(pt, isActive ? 9 : 6, dotPaint);

      final tp = TextPainter(
        text: TextSpan(
          text: '${i + 1}',
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: isActive ? accentColor : inkColor.withValues(alpha: 0.55),
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, pt + Offset(-tp.width / 2, 12));
    }

    final safeBeat = currentBeat % n;
    final from = points[safeBeat];
    final to = points[(safeBeat + 1) % n];
    final ctrl = _controlPoint(from, to, size, safeBeat);
    final easedT = Curves.easeInOutCubic.transform(
      beatProgress.clamp(0.0, 1.0),
    );
    final spherePos = isPlaying
        ? _quadraticBezier(from, ctrl, to, easedT)
        : points[0];

    if (isPlaying && beatProgress < 0.25) {
      final pulseAlpha = (1.0 - beatProgress / 0.25) * 0.35;
      canvas.drawCircle(
        from,
        24 * (1.0 - beatProgress),
        Paint()..color = accentColor.withValues(alpha: pulseAlpha),
      );
    }

    canvas.drawCircle(
      spherePos,
      18,
      Paint()..color = accentColor.withValues(alpha: 0.22),
    );
    canvas.drawCircle(spherePos, 10, Paint()..color = accentColor);

    // Puntos de subdivisión únicamente para compases compuestos ternarios (6/8, 9/8, 12/8)
    if (meter.isCompound && showTernaryDots) {
      const subCount = 3;
      final subY = size.height * 0.90;
      const spacing = 22.0;
      final startX = size.width / 2 - ((subCount - 1) * spacing) / 2;

      for (var s = 0; s < subCount; s++) {
        final activeSub = isPlaying && s == currentSubdivision;
        final center = Offset(startX + s * spacing, subY);
        canvas.drawCircle(
          center,
          activeSub ? 6.5 : 4.5,
          Paint()
            ..color = activeSub
                ? accentColor
                : trackColor.withValues(alpha: 0.9),
        );
      }
    }
  }

  @override
  bool shouldRepaint(SpatialMetronomePainter oldDelegate) {
    return oldDelegate.meter != meter ||
        oldDelegate.currentBeat != currentBeat ||
        oldDelegate.beatProgress != beatProgress ||
        oldDelegate.currentSubdivision != currentSubdivision ||
        oldDelegate.isPlaying != isPlaying ||
        oldDelegate.accentColor != accentColor ||
        oldDelegate.showTernaryDots != showTernaryDots;
  }
}
