import 'dart:math' as math;

import '../../../../core/music/music_theory.dart';
import '../entities/interval_entities.dart';

class GenerateIntervalQuestionUseCase {
  const GenerateIntervalQuestionUseCase();

  IntervalQuestion call({
    required Set<MusicalInterval> activePool,
    required IntervalDirection direction,
    required math.Random random,
  }) {
    final pool = activePool.isEmpty
        ? MusicalInterval.values
        : activePool.toList();
    final targetInterval = pool[random.nextInt(pool.length)];
    final baseMidi = 60 + random.nextInt(9);

    final actualDir = switch (direction) {
      IntervalDirection.ascending => 1,
      IntervalDirection.descending => -1,
      IntervalDirection.harmonic => 0,
      IntervalDirection.mixed => random.nextBool() ? 1 : -1,
    };

    final secondMidi = actualDir == -1
        ? baseMidi - targetInterval.semitones
        : baseMidi + targetInterval.semitones;

    return IntervalQuestion(
      baseMidi: baseMidi,
      secondMidi: secondMidi,
      actualDirection: actualDir,
      interval: targetInterval,
    );
  }
}
