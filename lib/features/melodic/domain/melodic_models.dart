import 'dart:math' as math;

import 'package:meta/meta.dart';

import '../../../core/music/music_theory.dart';

/// Salto máximo permitido entre notas consecutivas del dictado melódico.
enum MelodicMaxLeap {
  stepwise('Grados conjuntos', 1),
  thirds('Hasta 3as', 2),
  fifths('Hasta 5as', 4),
  octave('Hasta 8va', 7);

  const MelodicMaxLeap(this.label, this.maxScaleDegreeStep);
  final String label;
  final int maxScaleDegreeStep;
}

/// Especificación pedagógica por nivel para el modo Progresivo.
@immutable
class MelodicProgressiveSpec {
  const MelodicProgressiveSpec({
    required this.level,
    required this.key,
    required this.voiceCount,
    required this.meter,
    required this.bars,
    required this.maxLeap,
    required this.showBarLines,
    required this.description,
  });

  final int level;
  final MusicalKey key;
  final int voiceCount;
  final MeterSignature meter;
  final int bars;
  final MelodicMaxLeap maxLeap;
  final bool showBarLines;
  final String description;

  static MelodicProgressiveSpec forLevel(int level) {
    final safeLevel = level < 1 ? 1 : level;
    if (safeLevel == 1) {
      return const MelodicProgressiveSpec(
        level: 1,
        key: MusicalKey.cMajor,
        voiceCount: 1,
        meter: MeterSignature.twoFour,
        bars: 2,
        maxLeap: MelodicMaxLeap.stepwise,
        showBarLines: true,
        description: 'Do Mayor · 1 voz · 2/4 · 2 compases · grados conjuntos',
      );
    }
    if (safeLevel == 2) {
      return const MelodicProgressiveSpec(
        level: 2,
        key: MusicalKey.gMajor,
        voiceCount: 1,
        meter: MeterSignature.threeFour,
        bars: 2,
        maxLeap: MelodicMaxLeap.thirds,
        showBarLines: true,
        description: 'Sol Mayor · 1 voz · 3/4 · 2 compases · hasta 3as',
      );
    }
    if (safeLevel == 3) {
      return const MelodicProgressiveSpec(
        level: 3,
        key: MusicalKey.fMajor,
        voiceCount: 1,
        meter: MeterSignature.fourFour,
        bars: 2,
        maxLeap: MelodicMaxLeap.fifths,
        showBarLines: true,
        description: 'Fa Mayor · 1 voz · 4/4 · 2 compases · hasta 5as',
      );
    }
    if (safeLevel == 4) {
      return const MelodicProgressiveSpec(
        level: 4,
        key: MusicalKey.aMinor,
        voiceCount: 1,
        meter: MeterSignature.sixEight,
        bars: 2,
        maxLeap: MelodicMaxLeap.thirds,
        showBarLines: true,
        description: 'La menor · 1 voz · 6/8 · 2 compases · hasta 3as',
      );
    }
    if (safeLevel == 5) {
      return const MelodicProgressiveSpec(
        level: 5,
        key: MusicalKey.dMajor,
        voiceCount: 2,
        meter: MeterSignature.fourFour,
        bars: 2,
        maxLeap: MelodicMaxLeap.thirds,
        showBarLines: true,
        description: 'Re Mayor · 2 voces · 4/4 · 2 compases · hasta 3as',
      );
    }

    // Nivel 6+: alterna mayores y menores, 2-3 voces, métricas simples y compuestas, 3 compases, saltos de hasta 8va.
    final poolKeys = <MusicalKey>[
      MusicalKey.eMinor,
      MusicalKey.bbMajor,
      MusicalKey.dMinor,
      MusicalKey.aMajor,
      MusicalKey.gMinor,
      MusicalKey.ebMajor,
    ];
    final key = poolKeys[(safeLevel - 6) % poolKeys.length];
    final meters = <MeterSignature>[
      MeterSignature.fourFour,
      MeterSignature.sixEight,
      MeterSignature.nineEight,
    ];
    final meter = meters[(safeLevel - 6) % meters.length];
    final voiceCount = safeLevel >= 8 ? 3 : 2;

    return MelodicProgressiveSpec(
      level: safeLevel,
      key: key,
      voiceCount: voiceCount,
      meter: meter,
      bars: 3,
      maxLeap: MelodicMaxLeap.octave,
      showBarLines: true,
      description:
          '${key.name} · $voiceCount voces · ${meter.label} · 3 compases · hasta 8va',
    );
  }
}

@immutable
class MelodicDictation {
  const MelodicDictation({
    required this.key,
    required this.voiceCount,
    required this.beats,
    required this.voicesMidi,
    this.meter = MeterSignature.fourFour,
    this.bars = 1,
  });

  final MusicalKey key;
  final int voiceCount; // 1, 2, 3
  final int beats;
  final MeterSignature meter;
  final int bars;

  /// `voicesMidi[voiceIndex][beatIndex]`: 0 = Aguda, 1 = Media, 2 = Grave.
  final List<List<int>> voicesMidi;
}

abstract final class MelodicGenerator {
  static MelodicDictation generate({
    required MusicalKey key,
    required int voiceCount,
    int? beats,
    MeterSignature meter = MeterSignature.fourFour,
    int bars = 1,
    MelodicMaxLeap maxLeap = MelodicMaxLeap.thirds,
    required math.Random random,
  }) {
    final safeBars = bars < 1 ? 1 : bars;
    final totalBeats = beats ?? (meter.beatsPerBar * safeBars);
    final voices = <List<int>>[];

    // Voz 1 (Aguda): C4 (60) - G5 (79)
    voices.add(
      _generateLine(
        pool: key.diatonicNotesInRange(60, 79),
        beats: totalBeats,
        maxStep: maxLeap.maxScaleDegreeStep,
        random: random,
        startOnTonic: true,
        tonicPc: key.tonicPc,
      ),
    );

    if (voiceCount >= 2) {
      // Voz 2 (Media): G3 (55) - D5 (74), o Grave si solo son 2 voces
      final rangeLow = voiceCount == 2 ? 48 : 55;
      final rangeHigh = voiceCount == 2 ? 64 : 72;
      voices.add(
        _generateLine(
          pool: key.diatonicNotesInRange(rangeLow, rangeHigh),
          beats: totalBeats,
          maxStep: maxLeap.maxScaleDegreeStep,
          random: random,
          startOnTonic: true,
          tonicPc: key.tonicPc,
        ),
      );
    }

    if (voiceCount >= 3) {
      // Voz 3 (Grave): G2 (43) - C4 (60)
      voices.add(
        _generateLine(
          pool: key.diatonicNotesInRange(43, 60),
          beats: totalBeats,
          maxStep: maxLeap.maxScaleDegreeStep,
          random: random,
          startOnTonic: true,
          tonicPc: key.tonicPc,
        ),
      );
    }

    return MelodicDictation(
      key: key,
      voiceCount: voiceCount,
      beats: totalBeats,
      meter: meter,
      bars: safeBars,
      voicesMidi: voices,
    );
  }

  static List<int> _generateLine({
    required List<int> pool,
    required int beats,
    required int maxStep,
    required math.Random random,
    required bool startOnTonic,
    required int tonicPc,
  }) {
    if (pool.isEmpty) return List<int>.filled(beats, 60);
    var idx = pool.length ~/ 2;
    if (startOnTonic) {
      final tonicIdx = pool.indexWhere((m) => m % 12 == tonicPc);
      if (tonicIdx != -1) idx = tonicIdx;
    }

    final line = <int>[pool[idx]];
    final span = (maxStep * 2) + 1;
    for (var b = 1; b < beats; b++) {
      final step = random.nextInt(span) - maxStep;
      idx = (idx + step).clamp(0, pool.length - 1);
      line.add(pool[idx]);
    }
    return line;
  }
}
