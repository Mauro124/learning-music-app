import '../entities/melodic_evaluation.dart';
import '../melodic_models.dart';

class EvaluateMelodicAttemptUseCase {
  const EvaluateMelodicAttemptUseCase();

  MelodicEvaluation call({
    required MelodicDictation target,
    required List<List<int?>> userVoices,
  }) {
    var total = 0;
    var correct = 0;
    for (var v = 0; v < target.voiceCount; v++) {
      for (var b = 0; b < target.beats; b++) {
        total++;
        if (v < userVoices.length &&
            b < userVoices[v].length &&
            userVoices[v][b] == target.voicesMidi[v][b]) {
          correct++;
        }
      }
    }
    final accuracy = total > 0 ? ((correct / total) * 100).round() : 0;
    return MelodicEvaluation(
      correct: correct,
      total: total,
      accuracyPercent: accuracy,
      passed: total > 0 && correct == total,
    );
  }
}
