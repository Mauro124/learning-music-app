import '../rhythm_models.dart';

class EvaluateRhythmAttemptUseCase {
  const EvaluateRhythmAttemptUseCase();

  int call(List<RhythmToken> target, List<RhythmToken> answer) {
    return RhythmNotationEngine.compareAccuracy(target, answer);
  }
}
