import '../entities/practice_overview.dart';
import '../entities/study_goal_item.dart';
import '../repositories/practice_repository.dart';

class AddStudyGoalUseCase {
  const AddStudyGoalUseCase(this._repository);

  final PracticeRepository _repository;

  Future<PracticeOverview> call(
    PracticeOverview current, {
    required String title,
    required DateTime date,
    String? reminderTime,
    DateTime? reminderDateTime,
  }) async {
    final trimmed = title.trim();
    if (trimmed.isEmpty) return current;
    final item = StudyGoalItem(
      id: '${DateTime.now().microsecondsSinceEpoch}',
      title: trimmed,
      dateIso: PracticeOverview.formatDateIso(date),
      completed: false,
      reminderTime: reminderTime,
    );
    final next = current.copyWith(goals: [item, ...current.goals]);
    await _repository.saveOverview(next);

    if (reminderDateTime != null) {
      await _repository.scheduleGoalReminder(
        goal: item,
        scheduledDateTime: reminderDateTime,
      );
    }
    return next;
  }
}
