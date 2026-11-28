import 'package:meta/meta.dart';

import '../../../../core/audio/pcm_wav_synth.dart';
import '../../../../core/domain/music_module.dart';
import 'practice_session_log.dart';
import 'study_goal_item.dart';

@immutable
class PracticeOverview {
  const PracticeOverview({
    required this.sessions,
    required this.goals,
    this.dailyGoalMinutes = 15,
    this.userName,
    this.instrumentTimbre = InstrumentTimbre.acousticPiano,
    this.masterVolume = 0.85,
  });

  final List<PracticeSessionLog> sessions;
  final List<StudyGoalItem> goals;
  final int dailyGoalMinutes;
  final String? userName;
  final InstrumentTimbre instrumentTimbre;
  final double masterVolume;

  static String formatDateIso(DateTime date) {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  int minutesForDate(DateTime date) {
    final iso = formatDateIso(date);
    return sessions
        .where((s) => s.dateIso == iso)
        .fold(0, (sum, s) => sum + s.minutes);
  }

  int get streakDays {
    final activeDates = sessions.map((s) => s.dateIso).toSet();
    var count = 0;
    var cursor = DateTime.now();
    for (var i = 0; i < 365; i++) {
      final iso = formatDateIso(cursor);
      if (activeDates.contains(iso)) {
        count++;
        cursor = cursor.subtract(const Duration(days: 1));
      } else if (i == 0) {
        cursor = cursor.subtract(const Duration(days: 1));
      } else {
        break;
      }
    }
    return count;
  }

  PracticeOverview copyWith({
    List<PracticeSessionLog>? sessions,
    List<StudyGoalItem>? goals,
    int? dailyGoalMinutes,
    String? userName,
    InstrumentTimbre? instrumentTimbre,
    double? masterVolume,
  }) {
    return PracticeOverview(
      sessions: sessions ?? this.sessions,
      goals: goals ?? this.goals,
      dailyGoalMinutes: dailyGoalMinutes ?? this.dailyGoalMinutes,
      userName: userName ?? this.userName,
      instrumentTimbre: instrumentTimbre ?? this.instrumentTimbre,
      masterVolume: masterVolume ?? this.masterVolume,
    );
  }

  static PracticeOverview seededInitial() {
    final now = DateTime.now();
    final today = formatDateIso(now);
    final yesterday = formatDateIso(now.subtract(const Duration(days: 1)));
    final twoDaysAgo = formatDateIso(now.subtract(const Duration(days: 2)));

    return PracticeOverview(
      sessions: [
        PracticeSessionLog(
          id: 'seed-1',
          dateIso: today,
          module: MusicModule.melodic,
          minutes: 6,
          accuracyPercent: 88,
        ),
        PracticeSessionLog(
          id: 'seed-2',
          dateIso: today,
          module: MusicModule.rhythm,
          minutes: 4,
          accuracyPercent: 92,
        ),
        PracticeSessionLog(
          id: 'seed-3',
          dateIso: yesterday,
          module: MusicModule.intonation,
          minutes: 12,
          accuracyPercent: 85,
        ),
        PracticeSessionLog(
          id: 'seed-4',
          dateIso: twoDaysAgo,
          module: MusicModule.intervals,
          minutes: 10,
          accuracyPercent: 90,
        ),
      ],
      goals: [
        StudyGoalItem(
          id: 'goal-1',
          title: '15 min de entonación de escalas menores',
          dateIso: today,
          completed: false,
        ),
        StudyGoalItem(
          id: 'goal-2',
          title: '2 dictados rítmicos en 6/8',
          dateIso: today,
          completed: true,
        ),
      ],
    );
  }
}
