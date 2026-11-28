import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../metronome/presentation/widgets/spatial_metronome_painter.dart';
import '../../domain/rhythm_models.dart';
import 'rhythm_figure_icon.dart';

/// Pentagrama de percusión multi-renglón con métrica vertical (ej. 4 sobre 4)
/// y apilado automático debajo sin repetir la firma de compás.
class PercussionStaffView extends StatelessWidget {
  const PercussionStaffView({
    super.key,
    required this.meter,
    required this.voices,
    required this.lineColor,
    required this.noteColor,
    this.secondVoiceColor,
    this.bars = 2,
    this.hasAnacrusis = false,
    this.activeQuarterOffset,
    this.onTapToken,
  });

  final MeterSignature meter;
  final List<List<RhythmToken>> voices;
  final Color lineColor;
  final Color noteColor;
  final Color? secondVoiceColor;
  final int bars;
  final bool hasAnacrusis;
  final double? activeQuarterOffset;
  final void Function(int voiceIndex, int tokenIndex)? onTapToken;

  int get _systemCount => (bars / 2).ceil().clamp(1, 3);

  double get _totalHeight {
    final perSystem = voices.length > 1 ? 112.0 : 82.0;
    return perSystem * _systemCount + 12.0;
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: _totalHeight,
      width: double.infinity,
      child: LayoutBuilder(
        builder: (context, constraints) {
          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapDown: onTapToken == null
                ? null
                : (details) =>
                      _handleTap(details.localPosition, constraints.biggest),
            child: RepaintBoundary(
              child: CustomPaint(
                painter: _PercussionStaffPainter(
                  meter: meter,
                  voices: voices,
                  lineColor: lineColor,
                  noteColor: noteColor,
                  secondVoiceColor: secondVoiceColor ?? noteColor,
                  bars: bars,
                  hasAnacrusis: hasAnacrusis,
                  activeQuarterOffset: activeQuarterOffset,
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  void _handleTap(Offset pos, Size size) {
    if (voices.isEmpty) return;
    final systemHeight = size.height / _systemCount;
    final systemIdx = (pos.dy / systemHeight).floor().clamp(
      0,
      _systemCount - 1,
    );
    final localY = pos.dy - systemIdx * systemHeight;
    final voiceIndex = voices.length > 1 && localY > systemHeight * 0.5 ? 1 : 0;

    final tokens = voices[voiceIndex];
    if (tokens.isEmpty) return;

    final barCap = meter.barDurationInQuarters;
    final anacrusisQ = hasAnacrusis ? tokens.first.quarters : 0.0;
    final systemStartQ = systemIdx == 0
        ? 0.0
        : anacrusisQ + systemIdx * 2 * barCap;
    final systemBars = math.min(2, bars - systemIdx * 2);
    final systemQuarters =
        (systemIdx == 0 ? anacrusisQ : 0.0) + systemBars * barCap;

    final leftStart = systemIdx == 0 ? 52.0 : 22.0;
    final usableW = size.width - leftStart - 14.0;
    if (usableW <= 0) return;

    final tappedQ =
        systemStartQ + ((pos.dx - leftStart) / usableW) * systemQuarters;

    var cursor = 0.0;
    for (var i = 0; i < tokens.length; i++) {
      final end = cursor + tokens[i].quarters;
      if (tappedQ >= cursor - 0.15 && tappedQ <= end + 0.15) {
        onTapToken?.call(voiceIndex, i);
        return;
      }
      cursor = end;
    }
  }
}

class _PercussionStaffPainter extends CustomPainter {
  const _PercussionStaffPainter({
    required this.meter,
    required this.voices,
    required this.lineColor,
    required this.noteColor,
    required this.secondVoiceColor,
    required this.bars,
    required this.hasAnacrusis,
    required this.activeQuarterOffset,
  });

  final MeterSignature meter;
  final List<List<RhythmToken>> voices;
  final Color lineColor;
  final Color noteColor;
  final Color secondVoiceColor;
  final int bars;
  final bool hasAnacrusis;
  final double? activeQuarterOffset;

  @override
  void paint(Canvas canvas, Size size) {
    final systemCount = (bars / 2).ceil().clamp(1, 3);
    final systemHeight = size.height / systemCount;
    final barCap = meter.barDurationInQuarters;
    final voiceCount = voices.length.clamp(1, 2);

    final parts = meter.label.split('/');
    final topNum = parts.first;
    final botDen = parts.length > 1 ? parts[1] : '4';

    final stroke = Paint()
      ..color = lineColor
      ..strokeWidth = 1.5;

    final anacrusisQ =
        (hasAnacrusis && voices.isNotEmpty && voices.first.isNotEmpty)
        ? voices.first.first.quarters
        : 0.0;

    for (var s = 0; s < systemCount; s++) {
      final topY = s * systemHeight;
      final systemBars = math.min(2, bars - s * 2);
      final leftStart = s == 0 ? 52.0 : 22.0;
      const rightMargin = 14.0;
      final usableW = size.width - leftStart - rightMargin;

      final systemStartQ = s == 0 ? 0.0 : anacrusisQ + s * 2 * barCap;
      final systemQuarters = (s == 0 ? anacrusisQ : 0.0) + systemBars * barCap;
      final systemEndQ = systemStartQ + systemQuarters;

      for (var v = 0; v < voiceCount; v++) {
        final yLine =
            topY +
            (voiceCount == 1
                ? systemHeight * 0.56
                : (v == 0 ? systemHeight * 0.34 : systemHeight * 0.74));

        canvas.drawLine(
          Offset(12, yLine),
          Offset(size.width - rightMargin, yLine),
          stroke,
        );

        // Clave de percusión en cada renglón
        canvas.drawLine(
          Offset(14, yLine - 9),
          Offset(14, yLine + 9),
          Paint()
            ..color = lineColor
            ..strokeWidth = 2.6,
        );
        canvas.drawLine(
          Offset(19, yLine - 9),
          Offset(19, yLine + 9),
          Paint()
            ..color = lineColor
            ..strokeWidth = 2.6,
        );

        // Métrica VERTICAL solo en el primer renglón (no se repite abajo)
        if (s == 0) {
          _drawVerticalMeter(canvas, Offset(32, yLine), topNum, botDen);
        }

        // Barras divisoras de compás dentro del renglón
        if (s == 0 && anacrusisQ > 0) {
          final anaBarX = leftStart + (anacrusisQ / systemQuarters) * usableW;
          canvas.drawLine(
            Offset(anaBarX, yLine - 14),
            Offset(anaBarX, yLine + 14),
            stroke,
          );
        }
        for (var b = 1; b < systemBars; b++) {
          final qInSys = (s == 0 ? anacrusisQ : 0.0) + b * barCap;
          final bx = leftStart + (qInSys / systemQuarters) * usableW;
          canvas.drawLine(
            Offset(bx, yLine - 14),
            Offset(bx, yLine + 14),
            stroke,
          );
        }

        // Barra final del renglón (doble en el último)
        final isLastSystem = s == systemCount - 1;
        canvas.drawLine(
          Offset(size.width - rightMargin, yLine - 14),
          Offset(size.width - rightMargin, yLine + 14),
          Paint()
            ..color = lineColor
            ..strokeWidth = isLastSystem ? 2.4 : 1.5,
        );

        // Cursor de reproducción
        if (activeQuarterOffset != null &&
            activeQuarterOffset! >= systemStartQ &&
            activeQuarterOffset! <= systemEndQ) {
          final cx =
              leftStart +
              ((activeQuarterOffset! - systemStartQ) / systemQuarters) *
                  usableW;
          canvas.drawLine(
            Offset(cx, yLine - 20),
            Offset(cx, yLine + 20),
            Paint()
              ..color = noteColor.withValues(alpha: 0.45)
              ..strokeWidth = 4,
          );
        }

        // Dibujar figuras pertenecientes a este renglón
        final color = v == 0 ? noteColor : secondVoiceColor;
        var cursor = 0.0;
        for (final token in voices[v]) {
          if (cursor >= systemStartQ - 1e-4 && cursor < systemEndQ - 1e-4) {
            final x =
                leftStart +
                ((cursor - systemStartQ) / systemQuarters) * usableW +
                9;
            _drawToken(canvas, Offset(x, yLine), token, color);
          }
          cursor += token.quarters;
        }
      }
    }
  }

  void _drawVerticalMeter(
    Canvas canvas,
    Offset center,
    String top,
    String bottom,
  ) {
    final style = TextStyle(
      fontSize: 13,
      fontWeight: FontWeight.w800,
      height: 0.95,
      color: lineColor,
    );
    final tpTop = TextPainter(
      text: TextSpan(text: top, style: style),
      textDirection: TextDirection.ltr,
    )..layout();
    final tpBot = TextPainter(
      text: TextSpan(text: bottom, style: style),
      textDirection: TextDirection.ltr,
    )..layout();

    tpTop.paint(canvas, Offset(center.dx - tpTop.width / 2, center.dy - 14));
    tpBot.paint(canvas, Offset(center.dx - tpBot.width / 2, center.dy + 1));
  }

  void _drawToken(
    Canvas canvas,
    Offset center,
    RhythmToken token,
    Color color,
  ) {
    drawRhythmGlyph(
      canvas,
      center,
      token.type,
      color,
      dotted: token.dotted,
      scale: 0.92,
    );
  }

  @override
  bool shouldRepaint(_PercussionStaffPainter oldDelegate) {
    return oldDelegate.meter != meter ||
        oldDelegate.voices != voices ||
        oldDelegate.bars != bars ||
        oldDelegate.hasAnacrusis != hasAnacrusis ||
        oldDelegate.activeQuarterOffset != activeQuarterOffset;
  }
}
