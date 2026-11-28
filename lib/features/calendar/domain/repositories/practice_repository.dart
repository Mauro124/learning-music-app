import '../entities/practice_entities.dart';

/// Contrato de persistencia y recordatorios para el progreso y agenda de estudio.
abstract interface class PracticeRepository {
  Future<PracticeOverview> loadOverview(PracticeOverview fallback);
  Future<void> saveOverview(PracticeOverview overview);

  Future<void> scheduleGoalReminder({
    required StudyGoalItem goal,
    required DateTime scheduledDateTime,
  });

  Future<void> cancelGoalReminder(int notificationId);
}
