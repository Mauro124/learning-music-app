import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/audio/pcm_wav_synth.dart';
import '../../../../core/notifications/notification_service.dart';
import '../../domain/entities/practice_entities.dart';
import '../../domain/repositories/practice_repository.dart';

class SharedPrefsPracticeRepository implements PracticeRepository {
  SharedPrefsPracticeRepository({this.notificationService});

  static const String _sessionsKey = 'practice_sessions_v1';
  static const String _goalsKey = 'study_goals_v1';
  static const String _userNameKey = 'user_name_v1';
  static const String _timbreKey = 'instrument_timbre_v1';
  static const String _volumeKey = 'master_volume_v1';

  final NotificationService? notificationService;

  @override
  Future<PracticeOverview> loadOverview(PracticeOverview fallback) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final sessionsRaw = prefs.getString(_sessionsKey);
      final goalsRaw = prefs.getString(_goalsKey);
      final savedName = prefs.getString(_userNameKey);
      final savedTimbreName = prefs.getString(_timbreKey);
      final savedVolume = prefs.getDouble(_volumeKey);

      List<PracticeSessionLog>? loadedSessions;
      List<StudyGoalItem>? loadedGoals;

      if (sessionsRaw != null) {
        final decoded = jsonDecode(sessionsRaw) as List<dynamic>;
        loadedSessions = decoded
            .map((e) => PracticeSessionLog.fromJson(e as Map<String, dynamic>))
            .toList();
      }
      if (goalsRaw != null) {
        final decoded = jsonDecode(goalsRaw) as List<dynamic>;
        loadedGoals = decoded
            .map((e) => StudyGoalItem.fromJson(e as Map<String, dynamic>))
            .toList();
      }

      final timbre = InstrumentTimbre.values.firstWhere(
        (t) => t.name == savedTimbreName,
        orElse: () => InstrumentTimbre.acousticPiano,
      );

      return fallback.copyWith(
        sessions: loadedSessions ?? fallback.sessions,
        goals: loadedGoals ?? fallback.goals,
        userName: savedName,
        instrumentTimbre: timbre,
        masterVolume: (savedVolume ?? 0.85).clamp(0.0, 1.0),
      );
    } catch (_) {
      return fallback;
    }
  }

  @override
  Future<void> saveOverview(PracticeOverview overview) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _sessionsKey,
        jsonEncode(overview.sessions.map((e) => e.toJson()).toList()),
      );
      await prefs.setString(
        _goalsKey,
        jsonEncode(overview.goals.map((e) => e.toJson()).toList()),
      );
      if (overview.userName != null) {
        await prefs.setString(_userNameKey, overview.userName!);
      }
      await prefs.setString(_timbreKey, overview.instrumentTimbre.name);
      await prefs.setDouble(_volumeKey, overview.masterVolume);
    } catch (_) {}
  }

  @override
  Future<void> scheduleGoalReminder({
    required StudyGoalItem goal,
    required DateTime scheduledDateTime,
  }) async {
    await notificationService?.schedulePracticeReminder(
      id: goal.notificationId,
      title: goal.title,
      scheduledDateTime: scheduledDateTime,
    );
  }

  @override
  Future<void> cancelGoalReminder(int notificationId) async {
    await notificationService?.cancelReminder(notificationId);
  }
}
