import '../../../../core/music/music_theory.dart';

class EvaluateScaleFormulaUseCase {
  const EvaluateScaleFormulaUseCase();

  int call({required ScaleType target, required List<String> userSteps}) {
    final expected = target.stepLabels;
    if (expected.isEmpty) return 0;
    var correct = 0;
    for (var i = 0; i < expected.length; i++) {
      if (i < userSteps.length && userSteps[i] == expected[i]) {
        correct++;
      }
    }
    return ((correct / expected.length) * 100).round();
  }
}
