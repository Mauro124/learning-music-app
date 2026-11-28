import 'dart:math' as math;

import 'package:audioperspectiva_app/core/domain/music_module.dart';
import 'package:audioperspectiva_app/core/music/music_theory.dart';
import 'package:audioperspectiva_app/core/theme/domain/repositories/theme_repository.dart';
import 'package:audioperspectiva_app/core/theme/presentation/theme_commander.dart';
import 'package:audioperspectiva_app/features/calendar/domain/entities/practice_entities.dart';
import 'package:audioperspectiva_app/features/calendar/domain/repositories/practice_repository.dart';
import 'package:audioperspectiva_app/features/calendar/presentation/commander/practice_commander.dart';
import 'package:audioperspectiva_app/features/challenges/domain/challenge_models.dart';
import 'package:audioperspectiva_app/features/challenges/domain/repositories/challenges_repository.dart';
import 'package:audioperspectiva_app/features/challenges/presentation/commander/challenges_commander.dart';
import 'package:audioperspectiva_app/features/chords/domain/usecases/chords_usecases.dart';
import 'package:audioperspectiva_app/features/melodic/domain/melodic_models.dart';
import 'package:audioperspectiva_app/features/melodic/domain/usecases/melodic_usecases.dart';
import 'package:audioperspectiva_app/features/scales/domain/usecases/evaluate_scale_formula_usecase.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class _InMemoryThemeRepository implements ThemeRepository {
  ThemeMode _mode = ThemeMode.light;

  @override
  Future<ThemeMode> loadThemeMode() async => _mode;

  @override
  Future<void> saveThemeMode(ThemeMode mode) async {
    _mode = mode;
  }
}

class _InMemoryPracticeRepository implements PracticeRepository {
  PracticeOverview? _saved;
  final List<int> scheduledIds = <int>[];
  final List<int> cancelledIds = <int>[];

  @override
  Future<PracticeOverview> loadOverview(PracticeOverview fallback) async {
    return _saved ?? fallback;
  }

  @override
  Future<void> saveOverview(PracticeOverview overview) async {
    _saved = overview;
  }

  @override
  Future<void> scheduleGoalReminder({
    required StudyGoalItem goal,
    required DateTime scheduledDateTime,
  }) async {
    scheduledIds.add(goal.notificationId);
  }

  @override
  Future<void> cancelGoalReminder(int notificationId) async {
    cancelledIds.add(notificationId);
  }
}

class _InMemoryChallengesRepository implements ChallengesRepository {
  List<PeerChallenge>? _saved;

  @override
  Future<List<PeerChallenge>> loadChallenges(
    List<PeerChallenge> fallback,
  ) async {
    return _saved ?? fallback;
  }

  @override
  Future<void> saveChallenges(List<PeerChallenge> challenges) async {
    _saved = challenges;
  }
}

void main() {
  test(
    'ThemeCommander actualiza y persiste el modo oscuro explícitamente',
    () async {
      final repo = _InMemoryThemeRepository();
      final commander = ThemeCommander(repository: repo);
      addTearDown(commander.dispose);

      expect(commander.state.themeMode, ThemeMode.light);
      await commander.dispatch(const SetThemeModeIntent(ThemeMode.dark));
      expect(commander.state.themeMode, ThemeMode.dark);
      expect(await repo.loadThemeMode(), ThemeMode.dark);
    },
  );

  test(
    'PracticeCommander ejecuta UseCases y sincroniza agenda y sesiones',
    () async {
      final repo = _InMemoryPracticeRepository();
      final commander = PracticeCommander(repository: repo);
      addTearDown(commander.dispose);

      await commander.dispatch(const LoadPracticeIntent());
      expect(commander.state.hasLoadedPrefs, isTrue);

      await commander.dispatch(const SetUserNameIntent('Sofía'));
      expect(commander.state.userName, 'Sofía');

      final initialCount = commander.state.sessions.length;
      await commander.dispatch(
        const LogSessionIntent(
          module: MusicModule.melodic,
          minutes: 6,
          accuracyPercent: 92,
        ),
      );
      expect(commander.state.sessions.length, initialCount + 1);

      final targetDate = DateTime(2026, 11, 28, 18, 30);
      await commander.dispatch(
        AddStudyGoalIntent(
          title: 'Practicar intervalos',
          date: targetDate,
          reminderTime: '18:30',
          reminderDateTime: targetDate,
        ),
      );
      final goal = commander.state.goals.firstWhere(
        (g) => g.title == 'Practicar intervalos',
      );
      expect(repo.scheduledIds, contains(goal.notificationId));

      await commander.dispatch(
        ToggleStudyGoalIntent(goalId: goal.id, targetCompleted: true),
      );
      expect(
        commander.state.goals.firstWhere((g) => g.id == goal.id).completed,
        isTrue,
      );

      await commander.dispatch(DeleteStudyGoalIntent(goal));
      expect(repo.cancelledIds, contains(goal.notificationId));
    },
  );

  test('ChallengesCommander agrega y completa desafíos', () async {
    final repo = _InMemoryChallengesRepository();
    final commander = ChallengesCommander(repository: repo);
    addTearDown(commander.dispose);

    await commander.dispatch(const LoadChallengesIntent());
    const created = PeerChallenge(
      code: 'DO-999',
      title: 'Test Commander',
      authorName: 'Ana',
      message: 'Prueba',
      kind: ChallengeKind.rhythm,
      meterOrKeyLabel: '4/4',
      bpm: 80,
      maxListens: 3,
      payloadIds: ['quarter', 'quarter', 'half'],
    );
    await commander.dispatch(const AddOrUpdateChallengeIntent(created));
    expect(commander.findByCode('DO-999')?.title, 'Test Commander');

    await commander.dispatch(
      const MarkChallengeCompletedIntent(
        code: 'DO-999',
        accuracy: 100,
        completedSeconds: 24,
      ),
    );
    expect(commander.findByCode('DO-999')?.completedAccuracy, 100);
  });

  test('Domain UseCases evalúan dictados melódicos, escalas y acordes', () {
    const genMelodic = GenerateMelodicDictationUseCase();
    const evalMelodic = EvaluateMelodicAttemptUseCase();
    final dictation = genMelodic(
      key: MusicalKey.cMajor,
      voiceCount: 1,
      meter: MeterSignature.twoFour,
      bars: 2,
      maxLeap: MelodicMaxLeap.stepwise,
      random: math.Random(1),
    );
    final evalOk = evalMelodic(
      target: dictation,
      userVoices: [dictation.voicesMidi.first.map<int?>((m) => m).toList()],
    );
    expect(evalOk.passed, isTrue);
    expect(evalOk.accuracyPercent, 100);

    const evalScale = EvaluateScaleFormulaUseCase();
    expect(
      evalScale(target: ScaleType.major, userSteps: ScaleType.major.stepLabels),
      100,
    );

    const genChords = GenerateChordProgressionUseCase();
    const evalChords = EvaluateChordProgressionUseCase();
    final prog = genChords(
      key: MusicalKey.cMajor,
      random: math.Random(2),
      chordCount: 4,
      allowedRomans: {'I', 'IV', 'V'},
    );
    expect(
      evalChords(
        target: prog,
        answers: prog.map((c) => c.romanNumeral).toList(),
      ),
      100,
    );
  });
}
