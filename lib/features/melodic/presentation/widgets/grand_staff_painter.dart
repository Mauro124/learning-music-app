import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/music/music_theory.dart';

/// Dibuja un pentagrama interactivo con Claves vectoriales en tinta negra,
/// corchete en sistemas múltiples, métrica vertical, barras de compás opcionales
/// y soporte para dibujar líneas melódicas con el dedo.
class GrandStaffView extends StatelessWidget {
  const GrandStaffView({
    super.key,
    required this.voiceCount,
    required this.beats,
    required this.voicesMidi,
    required this.voiceColors,
    required this.staffLineColor,
    required this.activeBeat,
    this.clefColor = const Color(0xFF14161A),
    this.musicalKey,
    this.meter,
    this.bars = 1,
    this.showBarLines = false,
    this.onNoteTapped,
    this.height = 200,
  });

  final int voiceCount;
  final int beats;
  final List<List<int?>> voicesMidi;
  final List<Color> voiceColors;
  final Color staffLineColor;
  final Color clefColor;
  final int activeBeat;
  final MusicalKey? musicalKey;
  final MeterSignature? meter;
  final int bars;
  final bool showBarLines;
  final void Function(int beatIndex, int midi)? onNoteTapped;
  final double height;

  static const double _stepSpacing = 5.2;
  static const double _rightMargin = 16.0;

  bool get _hasTwoSystems => bars > 2;

  double _noteStartX(int systemIndex) {
    final hasMeterOnSys0 = systemIndex == 0 && meter != null && showBarLines;
    return hasMeterOnSys0 ? 74.0 : 50.0;
  }

  int _beatsInSystem0() {
    if (!_hasTwoSystems) return beats;
    final barsInSys0 = (bars / 2).ceil();
    if (meter != null) {
      return (barsInSys0 * meter!.beatsPerBar).clamp(1, beats);
    }
    return (beats / 2).ceil().clamp(1, beats);
  }

  @override
  Widget build(BuildContext context) {
    final effectiveHeight = _hasTwoSystems && height < 280 ? 320.0 : height;

    return SizedBox(
      height: effectiveHeight,
      width: double.infinity,
      child: LayoutBuilder(
        builder: (context, constraints) {
          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapDown: onNoteTapped == null
                ? null
                : (details) =>
                      _handleTap(details.localPosition, constraints.biggest),
            onPanStart: onNoteTapped == null
                ? null
                : (details) =>
                      _handleTap(details.localPosition, constraints.biggest),
            onPanUpdate: onNoteTapped == null
                ? null
                : (details) =>
                      _handleTap(details.localPosition, constraints.biggest),
            child: RepaintBoundary(
              child: CustomPaint(
                painter: GrandStaffPainter(
                  voiceCount: voiceCount,
                  beats: beats,
                  voicesMidi: voicesMidi,
                  voiceColors: voiceColors,
                  staffLineColor: staffLineColor,
                  clefColor: clefColor,
                  activeBeat: activeBeat,
                  preferFlats: musicalKey?.preferFlats ?? false,
                  showBeatGuides: onNoteTapped != null,
                  meter: meter,
                  bars: bars,
                  showBarLines: showBarLines,
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  void _handleTap(Offset pos, Size size) {
    if (beats <= 0) return;

    final systemCount = _hasTwoSystems ? 2 : 1;
    final systemHeight = size.height / systemCount;
    final systemIdx = _hasTwoSystems && pos.dy >= systemHeight ? 1 : 0;

    final beatsSys0 = _beatsInSystem0();
    final systemStartBeat = systemIdx == 0 ? 0 : beatsSys0;
    final systemBeats = systemIdx == 0 ? beatsSys0 : (beats - beatsSys0);
    if (systemBeats <= 0) return;

    final leftMargin = _noteStartX(systemIdx);
    final usableWidth = size.width - leftMargin - _rightMargin;
    if (usableWidth <= 0) return;

    final localBeat = ((pos.dx - leftMargin) / usableWidth * systemBeats)
        .floor()
        .clamp(0, systemBeats - 1);
    final rawBeat = (systemStartBeat + localBeat).clamp(0, beats - 1);

    final localY = pos.dy - (systemIdx * systemHeight);
    final isGrand = voiceCount > 1;
    final trebleBottomY = isGrand ? systemHeight * 0.42 : systemHeight * 0.68;
    final bassTopY = systemHeight * 0.62;

    final int diatonicStep;
    if (!isGrand || localY <= (trebleBottomY + bassTopY) / 2) {
      diatonicStep = (30 + ((trebleBottomY - localY) / _stepSpacing)).round();
    } else {
      diatonicStep = (26 - ((localY - bassTopY) / _stepSpacing)).round();
    }

    final midi = _diatonicStepToMidi(diatonicStep, musicalKey);
    onNoteTapped?.call(rawBeat, midi);
  }

  static int _diatonicStepToMidi(int step, MusicalKey? key) {
    const stepToPc = [0, 2, 4, 5, 7, 9, 11];
    final octave = (step ~/ 7);
    final degree = ((step % 7) + 7) % 7;
    var midi = (octave + 1) * 12 + stepToPc[degree];

    if (key != null) {
      final allowedPcs = key.scaleIntervals
          .map((i) => (key.tonicPc + i) % 12)
          .toSet();
      if (!allowedPcs.contains(midi % 12)) {
        if (allowedPcs.contains((midi + 1) % 12)) {
          midi += 1;
        } else if (allowedPcs.contains((midi + 11) % 12)) {
          midi -= 1;
        }
      }
    }

    return midi.clamp(36, 84);
  }
}

class GrandStaffPainter extends CustomPainter {
  const GrandStaffPainter({
    required this.voiceCount,
    required this.beats,
    required this.voicesMidi,
    required this.voiceColors,
    required this.staffLineColor,
    required this.clefColor,
    required this.activeBeat,
    this.preferFlats = false,
    this.showBeatGuides = false,
    this.meter,
    this.bars = 1,
    this.showBarLines = false,
  });

  final int voiceCount;
  final int beats;
  final List<List<int?>> voicesMidi;
  final List<Color> voiceColors;
  final Color staffLineColor;
  final Color clefColor;
  final int activeBeat;
  final bool preferFlats;
  final bool showBeatGuides;
  final MeterSignature? meter;
  final int bars;
  final bool showBarLines;

  static const double _stepSpacing = GrandStaffView._stepSpacing;
  static const double _rightMargin = GrandStaffView._rightMargin;

  bool get _hasTwoSystems => bars > 2;

  int _diatonicStep(int midi) {
    const pcToStep = [0, 0, 1, 1, 2, 3, 3, 4, 4, 5, 5, 6];
    final octave = (midi ~/ 12) - 1;
    final pc = ((midi % 12) + 12) % 12;
    return octave * 7 + pcToStep[pc];
  }

  String? _accidentalFor(int midi) {
    const blackPcs = {1, 3, 6, 8, 10};
    final pc = ((midi % 12) + 12) % 12;
    if (!blackPcs.contains(pc)) return null;
    return preferFlats ? '♭' : '♯';
  }

  @override
  void paint(Canvas canvas, Size size) {
    final systemCount = _hasTwoSystems ? 2 : 1;
    final systemHeight = size.height / systemCount;
    final barsInSys0 = _hasTwoSystems ? (bars / 2).ceil() : bars;
    final beatsSys0 = _hasTwoSystems
        ? (meter != null
              ? (barsInSys0 * meter!.beatsPerBar).clamp(1, beats)
              : (beats / 2).ceil().clamp(1, beats))
        : beats;

    for (var sys = 0; sys < systemCount; sys++) {
      final startBeat = sys == 0 ? 0 : beatsSys0;
      final sysBeats = sys == 0 ? beatsSys0 : (beats - beatsSys0);
      if (sysBeats <= 0) continue;

      final sysTop = sys * systemHeight;
      _paintSystem(
        canvas: canvas,
        size: size,
        sysIndex: sys,
        isLastSystem: sys == systemCount - 1,
        sysTop: sysTop,
        sysHeight: systemHeight,
        startBeat: startBeat,
        sysBeats: sysBeats,
      );
    }
  }

  void _paintSystem({
    required Canvas canvas,
    required Size size,
    required int sysIndex,
    required bool isLastSystem,
    required double sysTop,
    required double sysHeight,
    required int startBeat,
    required int sysBeats,
  }) {
    final isGrand = voiceCount > 1;
    // Líneas del pentagrama en tinta negra/oscura (clefColor) para máxima legibilidad.
    final linePaint = Paint()
      ..color = clefColor
      ..strokeWidth = 1.25;

    final leftX = isGrand ? 18.0 : 12.0;
    final hasMeter = sysIndex == 0 && meter != null && showBarLines;
    final noteStartX = hasMeter ? 74.0 : 50.0;
    final usableWidth = size.width - noteStartX - _rightMargin;
    final endX = size.width - _rightMargin;

    final trebleBottomY =
        sysTop + (isGrand ? sysHeight * 0.42 : sysHeight * 0.68);
    final trebleTopY = trebleBottomY - 4 * (_stepSpacing * 2);

    for (var i = 0; i < 5; i++) {
      final y = trebleBottomY - i * (_stepSpacing * 2);
      canvas.drawLine(Offset(leftX, y), Offset(endX, y), linePaint);
    }

    // Clave de Sol centrada en la 2da línea (Sol4)
    _drawVectorTrebleClef(
      canvas,
      Offset(leftX + 16, trebleBottomY - (_stepSpacing * 2)),
    );

    final bassTopY = sysTop + sysHeight * 0.62;
    final bassBottomY = bassTopY + 4 * (_stepSpacing * 2);
    if (isGrand) {
      for (var i = 0; i < 5; i++) {
        final y = bassTopY + i * (_stepSpacing * 2);
        canvas.drawLine(Offset(leftX, y), Offset(endX, y), linePaint);
      }

      // Barra vertical de unión del sistema y corchete curvo izquierdo
      canvas.drawLine(
        Offset(leftX, trebleTopY),
        Offset(leftX, bassBottomY),
        Paint()
          ..color = clefColor
          ..strokeWidth = 2.0,
      );
      _drawCurlyBrace(
        canvas,
        x: leftX - 2,
        topY: trebleTopY,
        bottomY: bassBottomY,
      );

      // Clave de Fa centrada en la 4ta línea desde abajo (2da desde arriba: Fa3)
      _drawVectorBassClef(
        canvas,
        Offset(leftX + 12, bassTopY + (_stepSpacing * 2)),
      );
    }

    // Métrica vertical (solo en el primer sistema y si showBarLines está activo)
    if (hasMeter && meter != null) {
      final numText = '${meter!.beatsPerBar}';
      final denText = meter!.isCompound ? '8' : '4';
      _drawVerticalMeter(
        canvas,
        x: leftX + 36,
        topStaffTopY: trebleTopY,
        topStaffBottomY: trebleBottomY,
        numerator: numText,
        denominator: denText,
      );
      if (isGrand) {
        _drawVerticalMeter(
          canvas,
          x: leftX + 36,
          topStaffTopY: bassTopY,
          topStaffBottomY: bassBottomY,
          numerator: numText,
          denominator: denText,
        );
      }
    }

    // Guías sutiles de pulso cuando es editable
    if (showBeatGuides && sysBeats > 0 && usableWidth > 0) {
      final guidePaint = Paint()
        ..color = staffLineColor.withValues(alpha: 0.16)
        ..strokeWidth = 1.0;
      for (var b = 0; b < sysBeats; b++) {
        final colX = noteStartX + (b + 0.5) * (usableWidth / sysBeats);
        canvas.drawLine(
          Offset(colX, trebleTopY - 8),
          Offset(colX, (isGrand ? bassBottomY : trebleBottomY) + 8),
          guidePaint,
        );
      }
    }

    // Barras de compás reales (solo cuando showBarLines es true)
    if (showBarLines && meter != null && sysBeats > 0 && usableWidth > 0) {
      final bpb = meter!.beatsPerBar;
      final barPaint = Paint()
        ..color = clefColor
        ..strokeWidth = 1.3;
      final sysBottom = isGrand ? bassBottomY : trebleBottomY;

      for (var localB = 1; localB < sysBeats; localB++) {
        final globalB = startBeat + localB;
        if (globalB % bpb == 0) {
          final barX = noteStartX + localB * (usableWidth / sysBeats);
          canvas.drawLine(
            Offset(barX, trebleTopY),
            Offset(barX, sysBottom),
            barPaint,
          );
        }
      }

      // Doble barra final en el último sistema, barra simple en el intermedio
      if (isLastSystem) {
        canvas.drawLine(
          Offset(endX - 4.5, trebleTopY),
          Offset(endX - 4.5, sysBottom),
          barPaint,
        );
        canvas.drawLine(
          Offset(endX, trebleTopY),
          Offset(endX, sysBottom),
          Paint()
            ..color = clefColor
            ..strokeWidth = 3.0,
        );
      } else {
        canvas.drawLine(
          Offset(endX, trebleTopY),
          Offset(endX, sysBottom),
          barPaint,
        );
      }
    }

    // Pulso activo durante reproducción
    if (activeBeat >= startBeat && activeBeat < startBeat + sysBeats) {
      final localActive = activeBeat - startBeat;
      final colX = noteStartX + (localActive + 0.5) * (usableWidth / sysBeats);
      final sysBottom = isGrand ? bassBottomY : trebleBottomY;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTRB(colX - 12, trebleTopY - 8, colX + 12, sysBottom + 8),
          const Radius.circular(10),
        ),
        Paint()..color = voiceColors.first.withValues(alpha: 0.14),
      );
    }

    // Cabezas de nota y alteraciones
    for (var v = 0; v < voicesMidi.length; v++) {
      final color = voiceColors[v % voiceColors.length];
      final notePaint = Paint()..color = color;
      final line = voicesMidi[v];

      for (var localB = 0; localB < sysBeats; localB++) {
        final globalB = startBeat + localB;
        if (globalB >= line.length) continue;
        final midi = line[globalB];
        if (midi == null) continue;

        final x = noteStartX + (localB + 0.5) * (usableWidth / sysBeats);
        final step = _diatonicStep(midi);

        final useBass = isGrand && midi < 60;
        final double y;
        if (!useBass) {
          y = trebleBottomY - (step - 30) * _stepSpacing;
        } else {
          y = bassTopY + (26 - step) * _stepSpacing;
        }

        // Líneas adicionales (C4 = step 28, arriba/abajo)
        if (step == 28 || (!useBass && step <= 28) || (useBass && step >= 28)) {
          canvas.drawLine(Offset(x - 10, y), Offset(x + 10, y), linePaint);
        }

        final acc = _accidentalFor(midi);
        if (acc != null) {
          final tp = TextPainter(
            text: TextSpan(
              text: acc,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: color,
              ),
            ),
            textDirection: TextDirection.ltr,
          )..layout();
          tp.paint(canvas, Offset(x - 14, y - tp.height / 2));
        }

        canvas.save();
        canvas.translate(x, y);
        canvas.rotate(-0.22);
        canvas.drawOval(
          Rect.fromCenter(center: Offset.zero, width: 10.5, height: 7.6),
          notePaint,
        );
        canvas.restore();
      }
    }
  }

  /// Corchete caligráfico `{` que une clave de Sol y clave de Fa.
  void _drawCurlyBrace(
    Canvas canvas, {
    required double x,
    required double topY,
    required double bottomY,
  }) {
    final midY = (topY + bottomY) / 2;
    final h = bottomY - topY;
    final curveW = math.min(11.0, h * 0.10);

    final path = Path()
      ..moveTo(x, topY)
      ..cubicTo(
        x - curveW * 1.15,
        topY + h * 0.14,
        x - curveW * 0.15,
        midY - h * 0.12,
        x - curveW * 1.35,
        midY,
      )
      ..cubicTo(
        x - curveW * 0.15,
        midY + h * 0.12,
        x - curveW * 1.15,
        bottomY - h * 0.14,
        x,
        bottomY,
      );

    canvas.drawPath(
      path,
      Paint()
        ..color = clefColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.3
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  void _drawVerticalMeter(
    Canvas canvas, {
    required double x,
    required double topStaffTopY,
    required double topStaffBottomY,
    required String numerator,
    required String denominator,
  }) {
    final midY = (topStaffTopY + topStaffBottomY) / 2;
    final style = TextStyle(
      fontSize: 16,
      fontWeight: FontWeight.w800,
      height: 1.0,
      color: clefColor,
    );
    final numTp = TextPainter(
      text: TextSpan(text: numerator, style: style),
      textDirection: TextDirection.ltr,
    )..layout();
    final denTp = TextPainter(
      text: TextSpan(text: denominator, style: style),
      textDirection: TextDirection.ltr,
    )..layout();

    numTp.paint(canvas, Offset(x - numTp.width / 2, midY - numTp.height + 1));
    denTp.paint(canvas, Offset(x - denTp.width / 2, midY + 1));
  }

  /// Clave de Sol caligráfica dibujada en tinta negra.
  void _drawVectorTrebleClef(Canvas canvas, Offset gLineCenter) {
    final stroke = Paint()
      ..color = clefColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final fill = Paint()..color = clefColor;
    final cx = gLineCenter.dx;
    final cy = gLineCenter.dy;

    final path = Path()
      ..moveTo(cx + 0.5, cy + 1.0)
      ..cubicTo(cx + 7.5, cy - 1.5, cx + 8.5, cy + 7.5, cx + 0.5, cy + 8.5)
      ..cubicTo(cx - 7.5, cy + 8.5, cx - 8.5, cy - 3.5, cx + 0.5, cy - 11.5)
      ..cubicTo(cx + 6.5, cy - 17.5, cx + 5.5, cy - 28.0, cx + 1.0, cy - 31.5)
      ..cubicTo(cx - 2.0, cy - 33.0, cx - 3.5, cy - 26.0, cx - 1.2, cy - 16.0)
      ..lineTo(cx + 1.2, cy + 15.5)
      ..cubicTo(cx + 1.4, cy + 21.0, cx - 4.0, cy + 21.5, cx - 6.0, cy + 18.0);

    canvas.drawPath(path, stroke);
    canvas.drawCircle(Offset(cx - 5.4, cy + 17.8), 2.2, fill);
  }

  /// Clave de Fa caligráfica dibujada en tinta negra.
  void _drawVectorBassClef(Canvas canvas, Offset fLineCenter) {
    final stroke = Paint()
      ..color = clefColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.round;
    final fill = Paint()..color = clefColor;

    final cx = fLineCenter.dx;
    final cy = fLineCenter.dy;

    canvas.drawCircle(Offset(cx - 2.0, cy), 3.1, fill);
    final arc = Path()
      ..moveTo(cx - 2.0, cy)
      ..cubicTo(cx + 0.5, cy - 11.0, cx + 13.0, cy - 9.5, cx + 12.2, cy + 1.5)
      ..cubicTo(cx + 11.5, cy + 11.5, cx + 2.0, cy + 18.0, cx - 3.5, cy + 21.0);
    canvas.drawPath(arc, stroke);

    canvas.drawCircle(Offset(cx + 16.0, cy - 4.2), 1.9, fill);
    canvas.drawCircle(Offset(cx + 16.0, cy + 4.2), 1.9, fill);
  }

  @override
  bool shouldRepaint(GrandStaffPainter oldDelegate) {
    return oldDelegate.voiceCount != voiceCount ||
        oldDelegate.beats != beats ||
        oldDelegate.activeBeat != activeBeat ||
        oldDelegate.voicesMidi != voicesMidi ||
        oldDelegate.preferFlats != preferFlats ||
        oldDelegate.clefColor != clefColor ||
        oldDelegate.meter != meter ||
        oldDelegate.bars != bars ||
        oldDelegate.showBarLines != showBarLines;
  }
}
