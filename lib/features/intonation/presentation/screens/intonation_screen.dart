import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_commander/flutter_commander.dart';

import '../../../../core/audio/pitch_detector_service.dart';
import '../../../../core/audio/yin_pitch_detector.dart';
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
import '../widgets/pitch_visualizers.dart';

enum IntonationVisualizerMode { orb, ribbon }

enum IntonationExerciseMode { singleNote, interval }

class IntonationScreen extends StatefulWidget {
  const IntonationScreen({super.key});

  @override
  State<IntonationScreen> createState() => _IntonationScreenState();
}

class _IntonationScreenState extends State<IntonationScreen> {
  final math.Random _random = math.Random();
  static const int _ribbonCapacity = 60;
  PitchDetectorService? _pitchDetector;
  bool _initializedServices = false;

  VocalRange _vocalRange = VocalRange.tenor;
  IntonationVisualizerMode _visualizerMode = IntonationVisualizerMode.orb;
  IntonationExerciseMode _exerciseMode = IntonationExerciseMode.singleNote;
  double _toleranceCents = 30.0; // Inicialmente al máximo

  late int _anchorMidi;
  late int _targetMidi;
  MusicalInterval _intervalTarget = MusicalInterval.perfectFifth;

  bool _micActive = false;
  bool _justConfirmed = false;
  bool _isPlayingRef = false;
  Timer? _refTimer;
  String? _permissionError;
  StreamSubscription<PitchReading>? _pitchSub;
  StreamSubscription<bool>? _runningSub;
  PitchReading _reading = PitchReading.silent;
  final List<double?> _ribbonHistory = List<double?>.filled(
    _ribbonCapacity,
    null,
    growable: true,
  );

  DateTime? _inTuneSince;
  double _holdProgress = 0.0;
  int _confirmedCount = 0;
  Timer? _confirmTimer;

  @override
  void initState() {
    super.initState();
    _pickNextTarget();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initializedServices) return;
    _initializedServices = true;
    final detector = context.services.pitchDetector;
    _pitchDetector = detector;
    _micActive = detector.isRunning;
    _runningSub = detector.runningState.listen((running) {
      if (!mounted) return;
      setState(() => _micActive = running);
    });
  }

  @override
  void dispose() {
    _confirmTimer?.cancel();
    _refTimer?.cancel();
    _pitchSub?.cancel();
    _runningSub?.cancel();
    if (_micActive) {
      _pitchDetector?.stop();
    }
    super.dispose();
  }

  void _pickNextTarget() {
    final span = _vocalRange.maxMidi - _vocalRange.minMidi;
    _anchorMidi = _vocalRange.minMidi + _random.nextInt(math.max(1, span - 7));
    if (_exerciseMode == IntonationExerciseMode.singleNote) {
      _targetMidi = _anchorMidi;
    } else {
      const intervals = [
        MusicalInterval.majorThird,
        MusicalInterval.perfectFourth,
        MusicalInterval.perfectFifth,
        MusicalInterval.octave,
      ];
      _intervalTarget = intervals[_random.nextInt(intervals.length)];
      _targetMidi = (_anchorMidi + _intervalTarget.semitones).clamp(
        _vocalRange.minMidi,
        _vocalRange.maxMidi,
      );
    }
    _inTuneSince = null;
    _holdProgress = 0.0;
  }

  Future<void> _setMicActive(bool enable) async {
    final detector = _pitchDetector ?? context.services.pitchDetector;
    if (!enable) {
      await _pitchSub?.cancel();
      _pitchSub = null;
      await detector.stop();
      if (!mounted) return;
      setState(() {
        _micActive = false;
        _reading = PitchReading.silent;
        _inTuneSince = null;
        _holdProgress = 0.0;
      });
      return;
    }

    final granted = await detector.start();
    if (!mounted) return;
    if (!granted) {
      setState(() {
        _micActive = false;
        _permissionError =
            'No pudimos iniciar el micrófono. Verifica el permiso en Ajustes.';
      });
      return;
    }

    _permissionError = null;
    await _pitchSub?.cancel();
    _pitchSub = detector.readings.listen(_onPitchReading);
    setState(() => _micActive = detector.isRunning);
  }

  void _onPitchReading(PitchReading reading) {
    if (!mounted || _justConfirmed) return;
    final targetHz = MusicTheory.midiToFrequency(_targetMidi);
    final centsToTarget = reading.isVoiced
        ? MusicTheory.centsBetween(reading.frequencyHz, targetHz)
        : 0.0;

    final inTune = reading.isVoiced && centsToTarget.abs() <= _toleranceCents;

    if (_ribbonHistory.length >= _ribbonCapacity) {
      _ribbonHistory.removeAt(0);
    }
    _ribbonHistory.add(reading.isVoiced ? centsToTarget : null);

    var nextHold = 0.0;
    if (inTune) {
      _inTuneSince ??= DateTime.now();
      final ms = DateTime.now().difference(_inTuneSince!).inMilliseconds;
      nextHold = (ms / 1350.0).clamp(0.0, 1.0);
      if (nextHold >= 1.0) {
        HapticFeedback.mediumImpact();
        context.services.audioSynth.playCheckChime();
        _confirmedCount++;
        context.dispatch<PracticeCommander>(
          const LogSessionIntent(
            module: MusicModule.intonation,
            minutes: 2,
            accuracyPercent: 95,
          ),
        );
        _justConfirmed = true;
        _confirmTimer?.cancel();
        _confirmTimer = Timer(const Duration(milliseconds: 750), () {
          if (!mounted) return;
          setState(() {
            _justConfirmed = false;
            _pickNextTarget();
          });
        });
      }
    } else {
      _inTuneSince = null;
    }

    setState(() {
      _reading = reading;
      _holdProgress = nextHold;
    });
  }

  Future<void> _stopReference() async {
    _refTimer?.cancel();
    await context.services.audioSynth.stopAll();
    if (mounted) setState(() => _isPlayingRef = false);
  }

  Future<void> _playReference() async {
    if (_micActive) {
      await _setMicActive(false);
    }
    if (!mounted) return;
    final midiToPlay = _exerciseMode == IntonationExerciseMode.singleNote
        ? _targetMidi
        : _anchorMidi;
    setState(() => _isPlayingRef = true);
    await context.services.audioSynth.playPianoNote(
      midiToPlay,
      durationSec: 1.1,
    );
    _refTimer?.cancel();
    _refTimer = Timer(const Duration(milliseconds: 1150), () {
      if (mounted) setState(() => _isPlayingRef = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final textTheme = Theme.of(context).textTheme;
    final pair = colors.forModule(MusicModule.intonation);

    final targetHz = MusicTheory.midiToFrequency(_targetMidi);
    final centsToTarget = _reading.isVoiced
        ? MusicTheory.centsBetween(_reading.frequencyHz, targetHz)
        : 0.0;
    final isInTune =
        _reading.isVoiced && centsToTarget.abs() <= _toleranceCents;

    return PracticeScaffold(
      module: MusicModule.intonation,
      settingsTitle: 'Ajustes de Entonación',
      settingsSubtitle: 'Rango vocal, modo y tolerancia de afinación.',
      settingsBuilder: (sheetContext) => StatefulBuilder(
        builder: (context, setSheetState) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Rango vocal', style: textTheme.titleMedium),
              const SizedBox(height: AppSpacing.sm),
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: VocalRange.values.map((r) {
                  return ChoiceChip(
                    label: Text(r.label),
                    selected: _vocalRange == r,
                    onSelected: (_) {
                      setState(() {
                        _vocalRange = r;
                        _pickNextTarget();
                      });
                      setSheetState(() {});
                    },
                  );
                }).toList(),
              ),
              const SizedBox(height: AppSpacing.lg),
              Text('Modo', style: textTheme.titleMedium),
              const SizedBox(height: AppSpacing.sm),
              Wrap(
                spacing: AppSpacing.sm,
                children: [
                  ChoiceChip(
                    label: const Text('Nota aislada'),
                    selected:
                        _exerciseMode == IntonationExerciseMode.singleNote,
                    onSelected: (_) {
                      setState(() {
                        _exerciseMode = IntonationExerciseMode.singleNote;
                        _pickNextTarget();
                      });
                      setSheetState(() {});
                    },
                  ),
                  ChoiceChip(
                    label: const Text('Intervalo'),
                    selected: _exerciseMode == IntonationExerciseMode.interval,
                    onSelected: (_) {
                      setState(() {
                        _exerciseMode = IntonationExerciseMode.interval;
                        _pickNextTarget();
                      });
                      setSheetState(() {});
                    },
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),
              Text(
                'Tolerancia: ±${_toleranceCents.round()} cents',
                style: textTheme.titleMedium,
              ),
              Slider(
                value: _toleranceCents,
                min: 8,
                max: 30,
                activeColor: pair.accent,
                onChanged: (v) {
                  setState(() => _toleranceCents = v);
                  setSheetState(() {});
                },
              ),
            ],
          );
        },
      ),
      body: ListView(
        children: [
          SegmentedButton<IntonationVisualizerMode>(
            segments: const [
              ButtonSegment<IntonationVisualizerMode>(
                value: IntonationVisualizerMode.orb,
                label: Text('Orbe Magnético'),
                icon: Icon(Icons.adjust_rounded, size: 18),
              ),
              ButtonSegment<IntonationVisualizerMode>(
                value: IntonationVisualizerMode.ribbon,
                label: Text('Río de afinación'),
                icon: Icon(Icons.show_chart_rounded, size: 18),
              ),
            ],
            selected: {_visualizerMode},
            onSelectionChanged: (sel) =>
                setState(() => _visualizerMode = sel.first),
          ),
          const SizedBox(height: AppSpacing.md),
          OrganicCard(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (_exerciseMode == IntonationExerciseMode.interval) ...[
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(AppSpacing.md),
                    decoration: BoxDecoration(
                      color: pair.surface,
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Canta ${_intervalTarget.fullName} ascendente',
                          style: textTheme.headlineMedium?.copyWith(
                            color: pair.accent,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Desde ${MusicTheory.midiToNoteName(_anchorMidi)} → Objetivo ${MusicTheory.midiToNoteName(_targetMidi)}',
                          style: textTheme.bodyMedium,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                ],
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 280),
                      transitionBuilder: (child, anim) => FadeTransition(
                        opacity: anim,
                        child: ScaleTransition(scale: anim, child: child),
                      ),
                      child: Column(
                        key: ValueKey<int>(_targetMidi),
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _exerciseMode == IntonationExerciseMode.singleNote
                                ? 'Canta esta nota'
                                : 'Nota objetivo',
                            style: textTheme.labelMedium,
                          ),
                          Text(
                            MusicTheory.midiToNoteName(_targetMidi),
                            style: textTheme.displaySmall,
                          ),
                        ],
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          _justConfirmed
                              ? '¡Afinado!'
                              : (_reading.isVoiced
                                    ? '${centsToTarget >= 0 ? "+" : ""}${centsToTarget.round()} cents'
                                    : (_micActive
                                          ? 'Escuchando...'
                                          : 'Micrófono apagado')),
                          style:
                              AppTypography.tabular(
                                textTheme.titleMedium ?? const TextStyle(),
                              ).copyWith(
                                color: (_justConfirmed || isInTune)
                                    ? colors.melodic.accent
                                    : pair.accent,
                              ),
                        ),
                        const SizedBox(height: 2),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'Afinadas: $_confirmedCount',
                              style: textTheme.bodySmall,
                            ),
                            const SizedBox(width: AppSpacing.xs),
                            TextButton.icon(
                              onPressed: () => setState(_pickNextTarget),
                              style: TextButton.styleFrom(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                minimumSize: Size.zero,
                                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              ),
                              icon: const Icon(
                                Icons.skip_next_rounded,
                                size: 18,
                              ),
                              label: const Text('Siguiente'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                if (_visualizerMode == IntonationVisualizerMode.orb)
                  MagneticPitchOrb(
                    centsOffset: centsToTarget,
                    isVoiced: _reading.isVoiced,
                    isInTune: isInTune,
                    holdProgress: _holdProgress,
                    justConfirmed: _justConfirmed,
                    inTuneColor: colors.melodic.accent,
                    outOfTuneColor: pair.accent,
                    trackColor: colors.border,
                    detectedNoteLabel: _reading.noteName,
                  )
                else
                  PitchRibbonView(
                    historyCents: List<double?>.of(_ribbonHistory),
                    toleranceCents: _toleranceCents,
                    inTuneColor: colors.melodic.accent,
                    lineColor: pair.accent,
                    gridColor: colors.border,
                  ),
              ],
            ),
          ),
          if (_permissionError != null) ...[
            const SizedBox(height: AppSpacing.md),
            OrganicCard(
              backgroundColor: colors.rhythmAndMetronome.surface,
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Text(_permissionError!, style: textTheme.bodyMedium),
            ),
          ],
        ],
      ),
      bottomAction: Row(
        children: [
          Expanded(
            child: HapticButton(
              label: _isPlayingRef ? 'Pausar' : 'Oír referencia',
              icon: _isPlayingRef
                  ? Icons.pause_rounded
                  : Icons.volume_up_rounded,
              variant: HapticButtonVariant.tonal,
              onPressed: _isPlayingRef ? _stopReference : _playReference,
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: HapticButton(
              label: _micActive ? 'Detener micrófono' : 'Activar micrófono',
              icon: _micActive ? Icons.mic_off_rounded : Icons.mic_rounded,
              accentColor: pair.accent,
              haptic: HapticIntensity.medium,
              onPressed: () => _setMicActive(!_micActive),
            ),
          ),
        ],
      ),
    );
  }
}
