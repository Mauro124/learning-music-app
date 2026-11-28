import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_commander/flutter_commander.dart';

import '../../../../core/audio/pcm_wav_synth.dart';
import '../../../../core/di/app_services.dart';
import '../../../../core/domain/music_module.dart';
import '../../../../core/music/music_theory.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/haptic_button.dart';
import '../../../../core/widgets/organic_card.dart';
import '../../../../core/widgets/practice_scaffold.dart';
import '../../../calendar/presentation/commander/practice_commander.dart';
import '../../../melodic/presentation/widgets/grand_staff_painter.dart';
import '../../../melodic/presentation/widgets/touch_piano_keyboard.dart';
import '../../domain/entities/interval_entities.dart';
import '../../domain/usecases/generate_interval_question_usecase.dart';

class IntervalsScreen extends StatefulWidget {
  const IntervalsScreen({super.key});

  @override
  State<IntervalsScreen> createState() => _IntervalsScreenState();
}

class _IntervalsScreenState extends State<IntervalsScreen> {
  final math.Random _random = math.Random();
  static const _generateQuestion = GenerateIntervalQuestionUseCase();

  IntervalDirection _direction = IntervalDirection.ascending;
  IntervalExerciseMode _exerciseMode = IntervalExerciseMode.earIdentify;
  final Set<MusicalInterval> _activePool = Set<MusicalInterval>.from(
    MusicalInterval.values,
  );

  late int _baseMidi;
  late int _secondMidi;
  late int _actualDir;
  late MusicalInterval _targetInterval;

  MusicalInterval? _selected;
  int? _writtenSecondMidi;
  bool _writeVerified = false;
  bool _isPlaying = false;
  Timer? _playStateTimer;
  int _sessionGoal = 10;
  int _completedCount = 0;
  int _correctCount = 0;

  @override
  void initState() {
    super.initState();
    _nextQuestion();
  }

  @override
  void dispose() {
    _playStateTimer?.cancel();
    super.dispose();
  }

  void _nextQuestion() {
    final q = _generateQuestion(
      activePool: _activePool,
      direction: _direction,
      random: _random,
    );
    _targetInterval = q.interval;
    _baseMidi = q.baseMidi;
    _actualDir = q.actualDirection;
    _secondMidi = q.secondMidi;

    _selected = null;
    _writtenSecondMidi = null;
    _writeVerified = false;
  }

  Future<void> _stopPlayback() async {
    _playStateTimer?.cancel();
    await context.services.audioSynth.stopAll();
    if (mounted) setState(() => _isPlaying = false);
  }

  Future<void> _playInterval() async {
    if (_exerciseMode == IntervalExerciseMode.visualWrite) return;
    final isHarmonic = _actualDir == 0;
    setState(() => _isPlaying = true);

    await context.services.audioSynth.playSequence([
      SynthNoteEvent(midi: _baseMidi, startSec: 0.0, durationSec: 0.75),
      SynthNoteEvent(
        midi: _secondMidi,
        startSec: isHarmonic ? 0.0 : 0.65,
        durationSec: 0.85,
      ),
    ]);

    _playStateTimer?.cancel();
    _playStateTimer = Timer(
      Duration(milliseconds: isHarmonic ? 900 : 1550),
      () {
        if (mounted) setState(() => _isPlaying = false);
      },
    );
  }

  void _answerIdentify(MusicalInterval choice) {
    if (_selected != null) return;
    HapticFeedback.mediumImpact();
    final isCorrect = choice == _targetInterval;
    if (isCorrect) {
      context.services.audioSynth.playCheckChime();
    }
    setState(() {
      _selected = choice;
      _completedCount++;
      if (isCorrect) _correctCount++;
    });
    context.dispatch<PracticeCommander>(
      LogSessionIntent(
        module: MusicModule.intervals,
        minutes: 2,
        accuracyPercent: isCorrect ? 100 : 0,
      ),
    );
  }

  void _verifyWritten() {
    if (_writtenSecondMidi == null || _writeVerified) return;
    HapticFeedback.mediumImpact();
    final isCorrect = _writtenSecondMidi == _secondMidi;
    if (isCorrect) {
      context.services.audioSynth.playCheckChime();
    }
    setState(() {
      _writeVerified = true;
      _completedCount++;
      if (isCorrect) _correctCount++;
    });
    context.dispatch<PracticeCommander>(
      LogSessionIntent(
        module: MusicModule.intervals,
        minutes: 3,
        accuracyPercent: isCorrect ? 100 : 0,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final textTheme = Theme.of(context).textTheme;
    final pair = colors.forModule(MusicModule.intervals);

    final isWriteMode = _exerciseMode != IntervalExerciseMode.earIdentify;
    final staffNotes = isWriteMode
        ? <List<int?>>[
            [_baseMidi, _writeVerified ? _secondMidi : _writtenSecondMidi],
          ]
        : <List<int?>>[
            _selected != null ? [_baseMidi, _secondMidi] : [_baseMidi, null],
          ];

    final dirLabel = switch (_actualDir) {
      -1 => 'descendente',
      0 => 'armónico',
      _ => 'ascendente',
    };

    return PracticeScaffold(
      module: MusicModule.intervals,
      settingsTitle: 'Ajustes de Intervalos',
      settingsSubtitle: 'Dirección e intervalos activos.',
      settingsBuilder: (sheetContext) => StatefulBuilder(
        builder: (context, setSheetState) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Dirección', style: textTheme.titleMedium),
              const SizedBox(height: AppSpacing.sm),
              Wrap(
                spacing: AppSpacing.sm,
                children: IntervalDirection.values.map((d) {
                  return ChoiceChip(
                    label: Text(d.label),
                    selected: _direction == d,
                    onSelected: (_) {
                      setState(() {
                        _direction = d;
                        _nextQuestion();
                      });
                      setSheetState(() {});
                    },
                  );
                }).toList(),
              ),
              const SizedBox(height: AppSpacing.lg),
              Text('Cantidad de intervalos', style: textTheme.titleMedium),
              const SizedBox(height: AppSpacing.sm),
              Wrap(
                spacing: AppSpacing.sm,
                children: [10, 15, 20].map((goal) {
                  return ChoiceChip(
                    label: Text('$goal intervalos'),
                    selected: _sessionGoal == goal,
                    onSelected: (_) {
                      setState(() {
                        _sessionGoal = goal;
                        _completedCount = 0;
                        _correctCount = 0;
                        _nextQuestion();
                      });
                      setSheetState(() {});
                    },
                  );
                }).toList(),
              ),
              const SizedBox(height: AppSpacing.lg),
              Text('Intervalos activos', style: textTheme.titleMedium),
              const SizedBox(height: AppSpacing.sm),
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: MusicalInterval.values.map((interval) {
                  final active = _activePool.contains(interval);
                  return FilterChip(
                    label: Text(interval.shortLabel),
                    selected: active,
                    onSelected: (val) {
                      setState(() {
                        if (val) {
                          _activePool.add(interval);
                        } else if (_activePool.length > 2) {
                          _activePool.remove(interval);
                        }
                      });
                      setSheetState(() {});
                    },
                  );
                }).toList(),
              ),
            ],
          );
        },
      ),
      body: ListView(
        children: [
          // Selector segmentado orgánico redondeado
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: colors.surfaceMuted,
              borderRadius: BorderRadius.circular(AppRadius.pill),
              border: Border.all(color: colors.border),
            ),
            child: Row(
              children: IntervalExerciseMode.values.map((m) {
                final selected = _exerciseMode == m;
                return Expanded(
                  child: GestureDetector(
                    onTap: () {
                      HapticFeedback.lightImpact();
                      setState(() {
                        _exerciseMode = m;
                        _nextQuestion();
                      });
                    },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      decoration: BoxDecoration(
                        color: selected ? colors.surface : Colors.transparent,
                        borderRadius: BorderRadius.circular(AppRadius.pill),
                      ),
                      child: Center(
                        child: Text(
                          m.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.labelLarge?.copyWith(
                            color: selected ? pair.accent : colors.inkSecondary,
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          OrganicCard(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Flexible(
                      child: Text(
                        _exerciseMode == IntervalExerciseMode.visualWrite
                            ? 'Escribe ${_targetInterval.fullName} $dirLabel'
                            : (_exerciseMode == IntervalExerciseMode.earWrite
                                  ? 'Escucha y toca la 2da nota'
                                  : 'Escucha el intervalo'),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.titleMedium,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: pair.surface,
                        borderRadius: BorderRadius.circular(AppRadius.pill),
                      ),
                      child: Text(
                        '$_completedCount / $_sessionGoal',
                        style: AppTypography.tabular(
                          textTheme.labelLarge ?? const TextStyle(),
                        ).copyWith(color: pair.accent),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xs),
                GrandStaffView(
                  voiceCount: 2,
                  beats: 2,
                  voicesMidi: staffNotes,
                  voiceColors: [pair.accent, colors.melodic.accent],
                  staffLineColor: colors.border,
                  clefColor: colors.inkPrimary,
                  activeBeat: -1,
                  height: 164,
                ),
                if (_selected != null) ...[
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    _selected == _targetInterval
                        ? '¡Correcto! ${_targetInterval.fullName}'
                        : 'Era ${_targetInterval.fullName} (${MusicTheory.midiToNoteName(_baseMidi)} → ${MusicTheory.midiToNoteName(_secondMidi)})',
                    style: textTheme.titleMedium?.copyWith(
                      color: _selected == _targetInterval
                          ? colors.melodic.accent
                          : colors.rhythmAndMetronome.accent,
                    ),
                  ),
                ],
                if (_writeVerified) ...[
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    _writtenSecondMidi == _secondMidi
                        ? '¡Exacto! ${_targetInterval.fullName} (${MusicTheory.midiToNoteName(_secondMidi)})'
                        : 'La nota correcta era ${MusicTheory.midiToNoteName(_secondMidi)} (${_targetInterval.fullName})',
                    style: textTheme.titleMedium?.copyWith(
                      color: _writtenSecondMidi == _secondMidi
                          ? colors.melodic.accent
                          : colors.rhythmAndMetronome.accent,
                    ),
                  ),
                ],
                const SizedBox(height: AppSpacing.sm),
                TouchPianoKeyboard(
                  startMidi: 48,
                  endMidi: 79,
                  height: 104,
                  showHeader: false,
                  highlightColor: pair.accent,
                  highlightedMidis: isWriteMode
                      ? {
                          _baseMidi,
                          if (_writtenSecondMidi != null) _writtenSecondMidi!,
                        }
                      : (_selected != null
                            ? {_baseMidi, _secondMidi}
                            : const {}),
                  onNotePressed: (midi) {
                    if (isWriteMode && !_writeVerified) {
                      setState(() => _writtenSecondMidi = midi);
                      if (_exerciseMode == IntervalExerciseMode.earWrite) {
                        context.services.audioSynth.playPianoNote(
                          midi,
                          durationSec: 0.45,
                        );
                      }
                    } else if (_exerciseMode ==
                        IntervalExerciseMode.earIdentify) {
                      context.services.audioSynth.playPianoNote(
                        midi,
                        durationSec: 0.45,
                      );
                    }
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          if (_exerciseMode == IntervalExerciseMode.earIdentify)
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: MusicalInterval.values.map((interval) {
                final isTarget =
                    _selected != null && interval == _targetInterval;
                final isWrongChoice =
                    _selected == interval && interval != _targetInterval;
                Color? bg;
                if (isTarget) bg = colors.melodic.surface;
                if (isWrongChoice) bg = colors.rhythmAndMetronome.surface;

                return SizedBox(
                  width: 96,
                  child: OrganicCard(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    borderRadius: 18,
                    backgroundColor: bg,
                    onTap: () => _answerIdentify(interval),
                    semanticLabel: interval.fullName,
                    child: Center(
                      child: Text(
                        interval.shortLabel,
                        style: textTheme.titleMedium,
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          if (_completedCount >= _sessionGoal) ...[
            const SizedBox(height: AppSpacing.md),
            OrganicCard(
              backgroundColor: colors.melodic.surface,
              borderColor: colors.melodic.accent,
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Serie completada: $_correctCount / $_sessionGoal aciertos',
                      style: textTheme.titleMedium?.copyWith(
                        color: colors.melodic.accent,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: () {
                      setState(() {
                        _completedCount = 0;
                        _correctCount = 0;
                        _nextQuestion();
                      });
                    },
                    child: const Text('Nueva serie'),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
      bottomAction: Row(
        children: [
          if (_exerciseMode != IntervalExerciseMode.visualWrite)
            Expanded(
              child: HapticButton(
                label: _isPlaying ? 'Pausar' : 'Escuchar',
                icon: _isPlaying
                    ? Icons.pause_rounded
                    : Icons.play_arrow_rounded,
                accentColor: pair.accent,
                onPressed: _isPlaying ? _stopPlayback : _playInterval,
              ),
            ),
          if (isWriteMode && !_writeVerified) ...[
            if (_exerciseMode != IntervalExerciseMode.visualWrite)
              const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: HapticButton(
                label: 'Verificar',
                icon: Icons.check_rounded,
                accentColor: colors.melodic.accent,
                onPressed: _writtenSecondMidi != null ? _verifyWritten : null,
              ),
            ),
          ],
          if (_selected != null || _writeVerified) ...[
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: HapticButton(
                label: 'Siguiente',
                icon: Icons.arrow_forward_rounded,
                accentColor: colors.melodic.accent,
                onPressed: () {
                  setState(_nextQuestion);
                  if (_exerciseMode != IntervalExerciseMode.visualWrite) {
                    _playInterval();
                  }
                },
              ),
            ),
          ],
        ],
      ),
    );
  }
}
