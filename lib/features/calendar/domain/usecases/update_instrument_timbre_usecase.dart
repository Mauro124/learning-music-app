import '../../../../core/audio/pcm_wav_synth.dart';
import '../entities/practice_overview.dart';
import '../repositories/practice_repository.dart';

class UpdateInstrumentTimbreUseCase {
  const UpdateInstrumentTimbreUseCase(this._repository);

  final PracticeRepository _repository;

  Future<PracticeOverview> call(
    PracticeOverview current,
    InstrumentTimbre timbre,
  ) async {
    if (current.instrumentTimbre == timbre) return current;
    final next = current.copyWith(instrumentTimbre: timbre);
    await _repository.saveOverview(next);
    return next;
  }
}
