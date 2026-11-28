import 'package:meta/meta.dart';

import '../../../../core/audio/pcm_wav_synth.dart';
import '../../domain/entities/practice_entities.dart';

@immutable
class PracticeState {
  const PracticeState({required this.overview, this.hasLoadedPrefs = false});

  factory PracticeState.initial() =>
      PracticeState(overview: PracticeOverview.seededInitial());

  final PracticeOverview overview;
  final bool hasLoadedPrefs;

  List<PracticeSessionLog> get sessions => overview.sessions;
  List<StudyGoalItem> get goals => overview.goals;
  int get dailyGoalMinutes => overview.dailyGoalMinutes;
  String? get userName => overview.userName;
  InstrumentTimbre get instrumentTimbre => overview.instrumentTimbre;
  double get masterVolume => overview.masterVolume;
  int get streakDays => overview.streakDays;

  int minutesForDate(DateTime date) => overview.minutesForDate(date);

  PracticeState copyWith({PracticeOverview? overview, bool? hasLoadedPrefs}) {
    return PracticeState(
      overview: overview ?? this.overview,
      hasLoadedPrefs: hasLoadedPrefs ?? this.hasLoadedPrefs,
    );
  }
}
