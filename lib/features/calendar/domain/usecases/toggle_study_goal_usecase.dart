import '../entities/practice_overview.dart';
import '../repositories/practice_repository.dart';

class ToggleStudyGoalUseCase {
  const ToggleStudyGoalUseCase(this._repository);

  final PracticeRepository _repository;

  Future<PracticeOverview> call(
    PracticeOverview current, {
    required String goalId,
    required bool targetCompleted,
  }) async {
    final updated = current.goals.map((g) {
      if (g.id != goalId) return g;
      return g.copyWith(completed: targetCompleted);
    }).toList();
    final next = current.copyWith(goals: updated);
    await _repository.saveOverview(next);
    return next;
  }
}
