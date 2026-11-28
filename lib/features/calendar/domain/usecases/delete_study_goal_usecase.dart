import '../entities/practice_overview.dart';
import '../entities/study_goal_item.dart';
import '../repositories/practice_repository.dart';

class DeleteStudyGoalUseCase {
  const DeleteStudyGoalUseCase(this._repository);

  final PracticeRepository _repository;

  Future<PracticeOverview> call(
    PracticeOverview current, {
    required StudyGoalItem goal,
  }) async {
    final next = current.copyWith(
      goals: current.goals.where((g) => g.id != goal.id).toList(),
    );
    await _repository.saveOverview(next);
    await _repository.cancelGoalReminder(goal.notificationId);
    return next;
  }
}
