import '../entities/practice_overview.dart';
import '../repositories/practice_repository.dart';

class LoadPracticeOverviewUseCase {
  const LoadPracticeOverviewUseCase(this._repository);

  final PracticeRepository _repository;

  Future<PracticeOverview> call(PracticeOverview fallback) {
    return _repository.loadOverview(fallback);
  }
}
