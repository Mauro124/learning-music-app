import '../../../../core/music/music_theory.dart';

class EvaluateChordProgressionUseCase {
  const EvaluateChordProgressionUseCase();

  int call({
    required List<VoicedChord> target,
    required List<String?> answers,
  }) {
    if (target.isEmpty) return 0;
    var correct = 0;
    for (var i = 0; i < target.length; i++) {
      if (i < answers.length && answers[i] == target[i].romanNumeral) {
        correct++;
      }
    }
    return ((correct / target.length) * 100).round();
  }
}
