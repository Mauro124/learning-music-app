import 'package:flutter/material.dart';

import '../../domain/rhythm_models.dart';

/// Dibuja la imagen musical de una figura o silencio rítmico sin texto.
class RhythmFigureIcon extends StatelessWidget {
  const RhythmFigureIcon({
    super.key,
    required this.type,
    required this.color,
    this.size = 32,
  });

  final RhythmFigureType type;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _RhythmFigurePainter(type: type, color: color),
      ),
    );
  }
}

/// Dibuja cualquier figura o silencio musical con tipografía caligráfica estándar
/// alrededor de [center]. Reutilizado en iconos, pentagrama de percusión y desafíos.
void drawRhythmGlyph(
  Canvas canvas,
  Offset center,
  RhythmFigureType type,
  Color color, {
  bool dotted = false,
  double scale = 1.0,
}) {
  final fill = Paint()..color = color;
  final stroke = Paint()
    ..color = color
    ..style = PaintingStyle.stroke
    ..strokeWidth = 2.0 * scale
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;

  canvas.save();
  canvas.translate(center.dx, center.dy);
  if (scale != 1.0) {
    canvas.scale(scale);
  }

  switch (type) {
    case RhythmFigureType.wholeRest:
      // Línea de referencia + bloque sólido colgando debajo
      canvas.drawLine(
        const Offset(-10, -2),
        const Offset(10, -2),
        Paint()
          ..color = color
          ..strokeWidth = 1.4,
      );
      canvas.drawRect(const Rect.fromLTWH(-5.5, -2, 11, 5.2), fill);
    case RhythmFigureType.halfRest:
      // Línea de referencia + bloque sólido apoyado encima
      canvas.drawLine(
        const Offset(-10, 3),
        const Offset(10, 3),
        Paint()
          ..color = color
          ..strokeWidth = 1.4,
      );
      canvas.drawRect(const Rect.fromLTWH(-5.5, -2.2, 11, 5.2), fill);
    case RhythmFigureType.quarterRest:
      // Silencio de negra caligráfico (𝄽)
      final qPath = Path()
        ..moveTo(-2.5, -11.5)
        ..lineTo(3.2, -5.0)
        ..cubicTo(0.2, -2.5, -3.5, -0.5, 1.5, 3.0)
        ..lineTo(4.0, 4.8)
        ..cubicTo(-0.5, 3.8, -3.8, 7.2, 1.2, 11.5);
      canvas.drawPath(
        qPath,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.4
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );
    case RhythmFigureType.eighthRest:
      // Silencio de corchea: cabeza redonda + arco cóncavo + tallo diagonal
      canvas.drawCircle(const Offset(-2.8, -4.5), 2.5, fill);
      final ePath = Path()
        ..moveTo(-1.2, -3.2)
        ..quadraticBezierTo(2.2, -2.2, 4.5, -5.5)
        ..lineTo(-0.8, 9.5);
      canvas.drawPath(ePath, stroke);
    case RhythmFigureType.sixteenthRest:
      // Silencio de semicorchea: dos cabezas apiladas + tallo diagonal único
      canvas.drawCircle(const Offset(-1.5, -7.2), 2.2, fill);
      canvas.drawCircle(const Offset(-3.5, -0.5), 2.2, fill);
      final sPath = Path()
        ..moveTo(0.0, -6.0)
        ..quadraticBezierTo(3.0, -5.2, 5.0, -8.2)
        ..lineTo(-0.8, 10.2)
        ..moveTo(-2.0, 0.5)
        ..quadraticBezierTo(1.2, 1.2, 3.0, -1.5);
      canvas.drawPath(sPath, stroke);
    case RhythmFigureType.whole:
      canvas.save();
      canvas.rotate(-0.18);
      canvas.drawOval(
        Rect.fromCenter(center: Offset.zero, width: 12.0, height: 8.0),
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.2,
      );
      canvas.restore();
    case RhythmFigureType.half:
    case RhythmFigureType.quarter:
    case RhythmFigureType.eighth:
    case RhythmFigureType.sixteenth:
      final isHalf = type == RhythmFigureType.half;
      const headOffset = Offset(-1.0, 4.5);
      canvas.save();
      canvas.translate(headOffset.dx, headOffset.dy);
      canvas.rotate(-0.24);
      canvas.drawOval(
        Rect.fromCenter(center: Offset.zero, width: 10.0, height: 7.0),
        isHalf ? stroke : fill,
      );
      canvas.restore();

      const stemX = 3.2;
      const stemTop = -15.5;
      canvas.drawLine(
        Offset(stemX, headOffset.dy - 1),
        const Offset(stemX, stemTop),
        stroke,
      );

      if (type == RhythmFigureType.eighth ||
          type == RhythmFigureType.sixteenth) {
        final flag = Path()
          ..moveTo(stemX, stemTop)
          ..quadraticBezierTo(
            stemX + 8.5,
            stemTop + 5.5,
            stemX + 5,
            stemTop + 12,
          );
        canvas.drawPath(flag, stroke);
      }
      if (type == RhythmFigureType.sixteenth) {
        final flag2 = Path()
          ..moveTo(stemX, stemTop + 5.8)
          ..quadraticBezierTo(
            stemX + 8.5,
            stemTop + 11.3,
            stemX + 5,
            stemTop + 17.8,
          );
        canvas.drawPath(flag2, stroke);
      }
  }

  if (dotted) {
    canvas.drawCircle(const Offset(10.0, 3.0), 2.1, fill);
  }

  canvas.restore();
}

class _RhythmFigurePainter extends CustomPainter {
  const _RhythmFigurePainter({required this.type, required this.color});

  final RhythmFigureType type;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    drawRhythmGlyph(
      canvas,
      Offset(size.width * 0.48, size.height * 0.56),
      type,
      color,
      scale: (size.width / 34.0).clamp(0.75, 1.4),
    );
  }

  @override
  bool shouldRepaint(_RhythmFigurePainter oldDelegate) {
    return oldDelegate.type != type || oldDelegate.color != color;
  }
}
