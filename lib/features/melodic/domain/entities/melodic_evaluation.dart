import 'package:meta/meta.dart';

@immutable
class MelodicEvaluation {
  const MelodicEvaluation({
    required this.correct,
    required this.total,
    required this.accuracyPercent,
    required this.passed,
  });

  final int correct;
  final int total;
  final int accuracyPercent;
  final bool passed;
}
