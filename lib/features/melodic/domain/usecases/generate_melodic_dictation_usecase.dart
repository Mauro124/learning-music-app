import 'dart:math' as math;

import '../../../../core/music/music_theory.dart';
import '../melodic_models.dart';

class GenerateMelodicDictationUseCase {
  const GenerateMelodicDictationUseCase();

  MelodicDictation call({
    required MusicalKey key,
    required int voiceCount,
    required MeterSignature meter,
    required int bars,
    required MelodicMaxLeap maxLeap,
    required math.Random random,
  }) {
    return MelodicGenerator.generate(
      key: key,
      voiceCount: voiceCount,
      meter: meter,
      bars: bars,
      maxLeap: maxLeap,
      random: random,
    );
  }
}
