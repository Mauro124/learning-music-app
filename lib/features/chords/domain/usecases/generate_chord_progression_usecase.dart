import 'dart:math' as math;

import '../../../../core/music/music_theory.dart';

class GenerateChordProgressionUseCase {
  const GenerateChordProgressionUseCase();

  List<VoicedChord> call({
    required MusicalKey key,
    required math.Random random,
    required int chordCount,
    required Set<String> allowedRomans,
  }) {
    return VoiceLeadingEngine.generateProgression(
      key: key,
      random: random,
      chordCount: chordCount,
      allowedRomans: allowedRomans,
    );
  }
}
