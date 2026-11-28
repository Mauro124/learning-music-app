import '../../../../core/music/music_theory.dart';
import '../rhythm_models.dart';

class ValidateRhythmBarsUseCase {
  const ValidateRhythmBarsUseCase();

  String? call(
    List<RhythmToken> tokens,
    MeterSignature meter, {
    int expectedBars = 2,
    RhythmStartType startType = RhythmStartType.thetic,
  }) {
    return RhythmNotationEngine.validateBars(
      tokens,
      meter,
      expectedBars: expectedBars,
      startType: startType,
    );
  }
}
