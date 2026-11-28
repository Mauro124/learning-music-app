import '../../../../core/domain/music_module.dart';
import '../entities/practice_overview.dart';
import '../entities/practice_session_log.dart';
import '../repositories/practice_repository.dart';

class LogPracticeSessionUseCase {
  const LogPracticeSessionUseCase(this._repository);

  final PracticeRepository _repository;

  Future<PracticeOverview> call(
    PracticeOverview current, {
    required MusicModule module,
    required int minutes,
    required int accuracyPercent,
  }) async {
    final now = DateTime.now();
    final entry = PracticeSessionLog(
      id: '${now.microsecondsSinceEpoch}',
      dateIso: PracticeOverview.formatDateIso(now),
      module: module,
      minutes: minutes,
      accuracyPercent: accuracyPercent.clamp(0, 100),
    );
    final next = current.copyWith(sessions: [entry, ...current.sessions]);
    await _repository.saveOverview(next);
    return next;
  }
}
