import '../entities/practice_overview.dart';
import '../repositories/practice_repository.dart';

class UpdateMasterVolumeUseCase {
  const UpdateMasterVolumeUseCase(this._repository);

  final PracticeRepository _repository;

  Future<PracticeOverview> call(
    PracticeOverview current,
    double targetVolume,
  ) async {
    final clamped = targetVolume.clamp(0.0, 1.0);
    if ((current.masterVolume - clamped).abs() < 0.001) return current;
    final next = current.copyWith(masterVolume: clamped);
    await _repository.saveOverview(next);
    return next;
  }
}
