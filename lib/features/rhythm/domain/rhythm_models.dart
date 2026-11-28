import 'dart:math' as math;

import 'package:meta/meta.dart';

import '../../../../core/music/music_theory.dart';

enum RhythmDifficulty {
  basic('Básico'),
  intermediate('Intermedio'),
  advanced('Avanzado');

  const RhythmDifficulty(this.label);
  final String label;
}

enum RhythmStartType {
  thetic('Tético'),
  anacrusis('Anacrúsico'),
  acephalous('Acéfalo');

  const RhythmStartType(this.label);
  final String label;
}

/// Figuras rítmicas individuales para escribir en pentagrama de percusión.
enum RhythmFigureType {
  whole('Redonda', 4.0, false),
  half('Blanca', 2.0, false),
  quarter('Negra', 1.0, false),
  eighth('Corchea', 0.5, false),
  sixteenth('Semicorchea', 0.25, false),
  wholeRest('Sil. redonda', 4.0, true),
  halfRest('Sil. blanca', 2.0, true),
  quarterRest('Sil. negra', 1.0, true),
  eighthRest('Sil. corchea', 0.5, true),
  sixteenthRest('Sil. semicorchea', 0.25, true);

  const RhythmFigureType(this.label, this.baseQuarters, this.isRest);

  final String label;
  final double baseQuarters;
  final bool isRest;
}

@immutable
class RhythmToken {
  const RhythmToken({required this.type, this.dotted = false});

  final RhythmFigureType type;
  final bool dotted;

  double get quarters => type.baseQuarters * (dotted ? 1.5 : 1.0);

  String serialize() => '${type.name}${dotted ? "*" : ""}';

  static RhythmToken? deserialize(String raw) {
    final dotted = raw.endsWith('*');
    final clean = dotted ? raw.substring(0, raw.length - 1) : raw;
    for (final t in RhythmFigureType.values) {
      if (t.name == clean) {
        return RhythmToken(type: t, dotted: dotted);
      }
    }
    return null;
  }
}

abstract final class RhythmNotationEngine {
  /// Valida que la secuencia complete [expectedBars] compases exactos.
  /// Si [startType] es anacrúsico, permite una anacrusa inicial (0.5 o 1.0 negras)
  /// antes de los [expectedBars] compases completos.
  static String? validateBars(
    List<RhythmToken> tokens,
    MeterSignature meter, {
    int expectedBars = 2,
    RhythmStartType startType = RhythmStartType.thetic,
  }) {
    if (tokens.isEmpty) {
      return 'El pentagrama está vacío. Completa $expectedBars compases de ${meter.label}.';
    }

    final barCap = meter.barDurationInQuarters;
    const eps = 1e-4;

    var startIdx = 0;
    if (startType == RhythmStartType.anacrusis) {
      final first = tokens.first;
      if (first.type.isRest || first.quarters >= barCap - eps) {
        return 'En comienzo anacrúsico, la primera figura debe ser una anacrusa sonora menor al compás.';
      }
      startIdx = 1;
    } else if (startType == RhythmStartType.acephalous &&
        !tokens.first.type.isRest) {
      return 'En comienzo acéfalo, el primer compás debe iniciar con un silencio.';
    }

    var barIndex = 1;
    var currentSum = 0.0;

    for (var i = startIdx; i < tokens.length; i++) {
      final token = tokens[i];
      currentSum += token.quarters;
      if (currentSum > barCap + eps) {
        final over = (currentSum - barCap).toStringAsFixed(2);
        return 'El compás $barIndex excede la métrica ${meter.label} por $over tiempos de negra.';
      }
      if ((currentSum - barCap).abs() <= eps) {
        barIndex++;
        currentSum = 0.0;
      }
    }

    if (currentSum > eps) {
      final missing = (barCap - currentSum).toStringAsFixed(2);
      return 'Compás $barIndex incompleto: faltan $missing tiempos de negra para cerrar ${meter.label}.';
    }

    final completedBars = barIndex - 1;
    if (completedBars < expectedBars) {
      return 'Completa los $expectedBars compases ($completedBars/$expectedBars completos).';
    }
    if (completedBars > expectedBars) {
      return 'Hay más de $expectedBars compases escritos.';
    }

    return null;
  }

  static List<double> extractOnsets(List<RhythmToken> tokens) {
    final onsets = <double>[];
    var cursor = 0.0;
    for (final token in tokens) {
      if (!token.type.isRest) {
        onsets.add((cursor * 100).round() / 100.0);
      }
      cursor += token.quarters;
    }
    return onsets;
  }

  static int compareAccuracy(
    List<RhythmToken> target,
    List<RhythmToken> answer,
  ) {
    final tOnsets = extractOnsets(target);
    final aOnsets = extractOnsets(answer);
    if (tOnsets.isEmpty && aOnsets.isEmpty) return 100;
    if (tOnsets.isEmpty || aOnsets.isEmpty) return 0;

    var matches = 0;
    for (final t in tOnsets) {
      final hasMatch = aOnsets.any((a) => (a - t).abs() <= 0.05);
      if (hasMatch) matches++;
    }
    final denom = math.max(tOnsets.length, aOnsets.length);
    return ((matches / denom) * 100).round().clamp(0, 100);
  }

  static List<RhythmToken> generateDictation({
    required MeterSignature meter,
    required RhythmDifficulty difficulty,
    required math.Random random,
    int bars = 2,
    RhythmStartType startType = RhythmStartType.thetic,
  }) {
    final result = <RhythmToken>[];
    final barCap = meter.barDurationInQuarters;
    const eps = 1e-4;

    if (startType == RhythmStartType.anacrusis) {
      result.add(
        random.nextBool()
            ? const RhythmToken(type: RhythmFigureType.quarter)
            : const RhythmToken(type: RhythmFigureType.eighth),
      );
    }

    for (var b = 0; b < bars; b++) {
      var remaining = barCap;
      var isFirstInBar = true;
      while (remaining > eps) {
        final candidates = _candidateTokens(
          remaining: remaining,
          isCompound: meter.isCompound,
          difficulty: difficulty,
          forceRest:
              b == 0 && isFirstInBar && startType == RhythmStartType.acephalous,
          forceNonRest:
              b == 0 && isFirstInBar && startType == RhythmStartType.thetic,
        );
        final chosen = candidates[random.nextInt(candidates.length)];
        result.add(chosen);
        remaining -= chosen.quarters;
        isFirstInBar = false;
      }
    }
    return result;
  }

  static List<RhythmToken> _candidateTokens({
    required double remaining,
    required bool isCompound,
    required RhythmDifficulty difficulty,
    bool forceRest = false,
    bool forceNonRest = false,
  }) {
    final pool = <RhythmToken>[
      const RhythmToken(type: RhythmFigureType.quarter),
      const RhythmToken(type: RhythmFigureType.eighth),
      const RhythmToken(type: RhythmFigureType.quarterRest),
      if (isCompound)
        const RhythmToken(type: RhythmFigureType.quarter, dotted: true),
      if (!isCompound) const RhythmToken(type: RhythmFigureType.half),
      if (difficulty != RhythmDifficulty.basic) ...[
        const RhythmToken(type: RhythmFigureType.eighthRest),
        const RhythmToken(type: RhythmFigureType.quarter, dotted: true),
      ],
      if (difficulty == RhythmDifficulty.advanced)
        const RhythmToken(type: RhythmFigureType.sixteenth),
    ];

    var fitting = pool.where((t) => t.quarters <= remaining + 1e-4).toList();
    if (forceRest) {
      final rests = fitting.where((t) => t.type.isRest).toList();
      if (rests.isNotEmpty) fitting = rests;
    } else if (forceNonRest) {
      final notes = fitting.where((t) => !t.type.isRest).toList();
      if (notes.isNotEmpty) fitting = notes;
    }

    if (fitting.isEmpty) {
      return [
        RhythmToken(
          type: forceRest
              ? RhythmFigureType.eighthRest
              : RhythmFigureType.sixteenth,
        ),
      ];
    }
    return fitting;
  }
}
