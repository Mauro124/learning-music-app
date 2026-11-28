import 'dart:math' as math;

import '../../../../core/music/music_theory.dart';
import '../rhythm_models.dart';

class GenerateRhythmDictationUseCase {
  const GenerateRhythmDictationUseCase();

  List<RhythmToken> call({
    required MeterSignature meter,
    required RhythmDifficulty difficulty,
    required math.Random random,
    int bars = 2,
    RhythmStartType startType = RhythmStartType.thetic,
  }) {
    return RhythmNotationEngine.generateDictation(
      meter: meter,
      difficulty: difficulty,
      random: random,
      bars: bars,
      startType: startType,
    );
  }
}
