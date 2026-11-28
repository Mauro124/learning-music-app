import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_commander/flutter_commander.dart';

import '../../../../core/audio/pcm_wav_synth.dart';
import '../../../../core/audio/pitch_detector_service.dart';
import '../../../../core/audio/yin_pitch_detector.dart';
import '../../../../core/di/app_services.dart';
import '../../../../core/domain/music_module.dart';
import '../../../../core/music/music_theory.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/edit_action_bar.dart';
import '../../../../core/widgets/haptic_button.dart';
import '../../../../core/widgets/organic_card.dart';
import '../../../../core/widgets/practice_scaffold.dart';
import '../../../calendar/presentation/commander/practice_commander.dart';
import '../../../melodic/presentation/widgets/touch_piano_keyboard.dart';
import '../../domain/usecases/evaluate_scale_formula_usecase.dart';

enum ScalePracticeMode { ear, voice }

class ScalesScreen extends StatefulWidget {
  const ScalesScreen({super.key});

  @override
  State<ScalesScreen> createState() => _ScalesScreenState();
}

class _ScalesScreenState extends State<ScalesScreen> {
  final math.Random _random = math.Random();
  static const _evaluateFormula = EvaluateScaleFormulaUseCase();
  PitchDetectorService? _pitchDetector;
  bool _initializedServices = false;

  ScalePracticeMode _mode = ScalePracticeMode.ear;
  int _rootMidi = 60; // C4
  bool _showDegreeStructure = true;

  // Cola barajada para evitar repetir secuencias consecutivas
  final List<ScaleType> _earQueue = <ScaleType>[];
  ScaleType _earTarget = ScaleType.major;
  final List<String> _userSteps = <String>[];
  bool _earVerified = false;
  int _earListenCount = 0;
  bool _slowPlayback = false;

  // Modo Voz
  ScaleType _voiceScale = ScaleType.major;
  int _voiceStepIndex = 0;
  bool _micActive = false;
  bool _isPlayingGuide = false;
  Timer? _guideTimer;
  StreamSubscription<PitchReading>? _pitchSub;
  StreamSubscription<bool>? _runningSub;
  DateTime? _stepHoldStart;
  PitchReading _lastReading = PitchReading.silent;
  double _stepProgress = 0.0;

  @override
  void initState() {
    super.initState();
    _nextEarScale();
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
    _guideTimer?.cancel();
    _pitchSub?.cancel();
    _runningSub?.cancel();
    if (_micActive) {
      _pitchDetector?.stop();
    }
    super.dispose();
  }

  void _nextEarScale() {
    if (_earQueue.isEmpty) {
      _earQueue.addAll(ScaleType.values);
      _earQueue.shuffle(_random);
      if (_earQueue.first == _earTarget && _earQueue.length > 1) {
        final first = _earQueue.removeAt(0);
        _earQueue.add(first);
      }
    }
    _earTarget = _earQueue.removeAt(0);
    _userSteps.clear();
    _earVerified = false;
    _earListenCount = 0;
    _slowPlayback = false;
  }

  Future<void> _playScale(ScaleType scale, {bool trackListen = false}) async {
    final useSlow = trackListen ? _slowPlayback : false;
    final stepSec = useSlow ? 0.56 : 0.28;
    final notes = scale.notesFromRoot(_rootMidi);
    final events = <SynthNoteEvent>[];
    for (var i = 0; i < notes.length; i++) {
      events.add(
        SynthNoteEvent(
          midi: notes[i],
          startSec: i * stepSec,
          durationSec: stepSec * 0.94,
        ),
      );
    }

    setState(() {
      _isPlayingGuide = true;
      if (trackListen) {
        _earListenCount++;
        // Primera escucha rápida; segunda escucha pasa automáticamente a lenta
        if (_earListenCount >= 1) {
          _slowPlayback = true;
        }
      }
    });
    await context.services.audioSynth.playSequence(events);
    _guideTimer?.cancel();
    _guideTimer = Timer(
      Duration(milliseconds: (notes.length * stepSec * 1000).round() + 180),
      () {
        if (mounted) setState(() => _isPlayingGuide = false);
      },
    );
  }

  Future<void> _pauseGuide() async {
    _guideTimer?.cancel();
    await context.services.audioSynth.stopAll();
    if (mounted) setState(() => _isPlayingGuide = false);
  }

  void _addScaleStep(String step) {
    if (_earVerified || _userSteps.length >= _earTarget.stepLabels.length) {
      return;
    }
    HapticFeedback.lightImpact();
    setState(() => _userSteps.add(step));
  }

  void _undoScaleStep() {
    if (_earVerified || _userSteps.isEmpty) return;
    HapticFeedback.lightImpact();
    setState(() => _userSteps.removeLast());
  }

  void _clearScaleSteps() {
    if (_earVerified || _userSteps.isEmpty) return;
    HapticFeedback.lightImpact();
    setState(() => _userSteps.clear());
  }

  void _verifyEarFormula() {
    if (_earVerified || _userSteps.length < _earTarget.stepLabels.length) {
      return;
    }
    HapticFeedback.mediumImpact();
    final accuracy = _evaluateFormula(
      target: _earTarget,
      userSteps: _userSteps,
    );
    if (accuracy == 100) {
      context.services.audioSynth.playCheckChime();
    }
    setState(() => _earVerified = true);
    context.dispatch<PracticeCommander>(
      LogSessionIntent(
        module: MusicModule.scales,
        minutes: 3,
        accuracyPercent: accuracy,
      ),
    );
  }

  Future<void> _setVoiceMic(bool enable) async {
    final detector = _pitchDetector ?? context.services.pitchDetector;
    if (!enable) {
      await _pitchSub?.cancel();
      _pitchSub = null;
      await detector.stop();
      if (!mounted) return;
      setState(() {
        _micActive = false;
        _stepHoldStart = null;
        _stepProgress = 0.0;
        _lastReading = PitchReading.silent;
      });
      return;
    }

    final ok = await detector.start();
    if (!mounted || !ok) return;
    await _pitchSub?.cancel();
    _pitchSub = detector.readings.listen(_onVoicePitch);
    setState(() {
      _micActive = detector.isRunning;
      _voiceStepIndex = 0;
      _stepHoldStart = null;
      _stepProgress = 0.0;
    });
  }

  void _onVoicePitch(PitchReading reading) {
    if (!mounted) return;
    if (!reading.isVoiced) {
      setState(() {
        _lastReading = PitchReading.silent;
        _stepHoldStart = null;
        _stepProgress = 0.0;
      });
      return;
    }

    final notes = _voiceScale.notesFromRoot(_rootMidi);
    if (_voiceStepIndex >= notes.length) return;

    final targetHz = MusicTheory.midiToFrequency(notes[_voiceStepIndex]);
    final cents = MusicTheory.centsBetween(reading.frequencyHz, targetHz);

    var nextProgress = 0.0;
    if (cents.abs() <= 22.0) {
      _stepHoldStart ??= DateTime.now();
      final ms = DateTime.now().difference(_stepHoldStart!).inMilliseconds;
      nextProgress = (ms / 500.0).clamp(0.0, 1.0);
      if (ms >= 500) {
        HapticFeedback.lightImpact();
        _stepHoldStart = null;
        nextProgress = 0.0;
        _voiceStepIndex++;
        if (_voiceStepIndex >= notes.length) {
          HapticFeedback.mediumImpact();
          context.services.audioSynth.playCheckChime();
          context.dispatch<PracticeCommander>(
            const LogSessionIntent(
              module: MusicModule.scales,
              minutes: 3,
              accuracyPercent: 100,
            ),
          );
        }
      }
    } else {
      _stepHoldStart = null;
    }

    setState(() {
      _lastReading = reading;
      _stepProgress = nextProgress;
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final textTheme = Theme.of(context).textTheme;
    final pair = colors.forModule(MusicModule.scales);

    final activeScale = _mode == ScalePracticeMode.ear
        ? _earTarget
        : _voiceScale;
    final notes = activeScale.notesFromRoot(_rootMidi);
    final spelledNames = MusicTheory.spellScaleNotes(_rootMidi, activeScale);

    String voiceFeedback = 'Canta la 1ra nota para comenzar';
    Color voiceFeedbackColor = colors.inkSecondary;
    if (_mode == ScalePracticeMode.voice && _voiceStepIndex < notes.length) {
      final targetMidi = notes[_voiceStepIndex];
      final targetName = spelledNames[_voiceStepIndex];
      if (!_micActive) {
        voiceFeedback =
            'Activa el micrófono y entona $targetName (grado ${_voiceStepIndex + 1})';
      } else if (!_lastReading.isVoiced) {
        voiceFeedback = 'Esperando tu voz para $targetName...';
      } else {
        final targetHz = MusicTheory.midiToFrequency(targetMidi);
        final cents = MusicTheory.centsBetween(
          _lastReading.frequencyHz,
          targetHz,
        );
        if (cents.abs() <= 22.0) {
          voiceFeedback = '¡Afinado en $targetName! Mantén...';
          voiceFeedbackColor = colors.melodic.accent;
        } else if (cents < 0) {
          voiceFeedback =
              'Escuchado ${_lastReading.noteName} · Sube hacia $targetName';
          voiceFeedbackColor = pair.accent;
        } else {
          voiceFeedback =
              'Escuchado ${_lastReading.noteName} · Baja hacia $targetName';
          voiceFeedbackColor = pair.accent;
        }
      }
    }

    return PracticeScaffold(
      module: MusicModule.scales,
      settingsTitle: 'Ajustes de Escalas',
      settingsSubtitle: 'Tónica base, estructura visual y escala para entonar.',
      settingsBuilder: (sheetContext) => StatefulBuilder(
        builder: (context, setSheetState) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                title: const Text('Mostrar estructura de grados'),
                value: _showDegreeStructure,
                onChanged: (val) {
                  setState(() => _showDegreeStructure = val);
                  setSheetState(() {});
                },
              ),
              const SizedBox(height: AppSpacing.md),
              Text('Tónica base', style: textTheme.titleMedium),
              const SizedBox(height: AppSpacing.sm),
              Wrap(
                spacing: AppSpacing.sm,
                children: [60, 62, 64, 65, 67, 69].map((m) {
                  return ChoiceChip(
                    label: Text(MusicTheory.midiToNoteName(m)),
                    selected: _rootMidi == m,
                    onSelected: (_) {
                      setState(() {
                        _rootMidi = m;
                        _voiceStepIndex = 0;
                      });
                      setSheetState(() {});
                    },
                  );
                }).toList(),
              ),
              if (_mode == ScalePracticeMode.voice) ...[
                const SizedBox(height: AppSpacing.lg),
                Text('Escala a entonar', style: textTheme.titleMedium),
                const SizedBox(height: AppSpacing.sm),
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.sm,
                  children: ScaleType.values.map((s) {
                    return ChoiceChip(
                      label: Text(s.label),
                      selected: _voiceScale == s,
                      onSelected: (_) {
                        setState(() {
                          _voiceScale = s;
                          _voiceStepIndex = 0;
                        });
                        setSheetState(() {});
                      },
                    );
                  }).toList(),
                ),
              ],
            ],
          );
        },
      ),
      body: ListView(
        children: [
          Row(
            children: [
              Expanded(
                child: ChoiceChip(
                  label: const Center(child: Text('Reconocer (Oído)')),
                  selected: _mode == ScalePracticeMode.ear,
                  onSelected: (_) {
                    if (_micActive) _setVoiceMic(false);
                    setState(() => _mode = ScalePracticeMode.ear);
                  },
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: ChoiceChip(
                  label: const Center(child: Text('Entonar (Voz)')),
                  selected: _mode == ScalePracticeMode.voice,
                  onSelected: (_) {
                    setState(() {
                      _mode = ScalePracticeMode.voice;
                      _voiceStepIndex = 0;
                    });
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          if (_showDegreeStructure)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.md),
              child: OrganicCard(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Flexible(
                          child: Text(
                            _mode == ScalePracticeMode.ear
                                ? (_earVerified
                                      ? _earTarget.label
                                      : 'Arma la fórmula de la escala')
                                : _voiceScale.label,
                            overflow: TextOverflow.ellipsis,
                            style: textTheme.titleLarge,
                          ),
                        ),
                        if (_mode == ScalePracticeMode.ear)
                          Wrap(
                            spacing: 6,
                            children: [
                              ChoiceChip(
                                label: const Text('Rápida'),
                                selected: !_slowPlayback,
                                onSelected: (_) =>
                                    setState(() => _slowPlayback = false),
                              ),
                              ChoiceChip(
                                label: const Text('Lenta'),
                                selected: _slowPlayback,
                                onSelected: (_) =>
                                    setState(() => _slowPlayback = true),
                              ),
                            ],
                          ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.md),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: List.generate(notes.length, (i) {
                          final isChar =
                              _mode == ScalePracticeMode.ear &&
                              _earVerified &&
                              _earTarget.characteristicIndices.contains(i);
                          final isDoneVoice =
                              _mode == ScalePracticeMode.voice &&
                              i < _voiceStepIndex;
                          final isCurrentVoice =
                              _mode == ScalePracticeMode.voice &&
                              i == _voiceStepIndex;

                          final nodeBg = isDoneVoice
                              ? colors.melodic.surface
                              : (isChar || isCurrentVoice)
                              ? pair.surface
                              : colors.surfaceMuted;
                          final nodeBorder = isDoneVoice
                              ? colors.melodic.accent
                              : (isChar || isCurrentVoice)
                              ? pair.accent
                              : colors.border;

                          final String stepText;
                          Color stepColor = colors.inkSecondary;
                          if (_mode == ScalePracticeMode.voice) {
                            stepText = activeScale.stepLabels[i];
                          } else if (i < _userSteps.length) {
                            stepText = _userSteps[i];
                            if (_earVerified) {
                              stepColor = stepText == _earTarget.stepLabels[i]
                                  ? colors.melodic.accent
                                  : colors.rhythmAndMetronome.accent;
                            } else {
                              stepColor = pair.accent;
                            }
                          } else {
                            stepText = '?';
                          }

                          return Row(
                            children: [
                              Column(
                                children: [
                                  Container(
                                    width: 44,
                                    height: 44,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: nodeBg,
                                      border: Border.all(
                                        color: nodeBorder,
                                        width: isCurrentVoice ? 2.5 : 1.5,
                                      ),
                                    ),
                                    child: Center(
                                      child: Text(
                                        _mode == ScalePracticeMode.ear &&
                                                !_earVerified &&
                                                i > 0
                                            ? '${i + 1}°'
                                            : spelledNames[i],
                                        style: textTheme.labelLarge,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text('${i + 1}°', style: textTheme.bodySmall),
                                ],
                              ),
                              if (i < activeScale.stepLabels.length)
                                Container(
                                  margin: const EdgeInsets.only(
                                    bottom: 18,
                                    left: 4,
                                    right: 4,
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: colors.surfaceMuted,
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(
                                      color: stepColor.withValues(alpha: 0.45),
                                    ),
                                  ),
                                  child: Text(
                                    _mode == ScalePracticeMode.ear &&
                                            _earVerified &&
                                            stepText != _earTarget.stepLabels[i]
                                        ? '$stepText (${_earTarget.stepLabels[i]})'
                                        : stepText,
                                    style: textTheme.bodySmall?.copyWith(
                                      fontWeight: FontWeight.w700,
                                      color: stepColor,
                                    ),
                                  ),
                                ),
                            ],
                          );
                        }),
                      ),
                    ),
                    if (_mode == ScalePracticeMode.ear && _earVerified) ...[
                      const SizedBox(height: AppSpacing.md),
                      Text(_earTarget.hint, style: textTheme.bodyMedium),
                    ],
                  ],
                ),
              ),
            ),
          if (_mode == ScalePracticeMode.voice) ...[
            OrganicCard(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _voiceStepIndex >= notes.length
                        ? '¡Escala completada!'
                        : voiceFeedback,
                    style: textTheme.titleMedium?.copyWith(
                      color: _voiceStepIndex >= notes.length
                          ? colors.melodic.accent
                          : voiceFeedbackColor,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  LinearProgressIndicator(
                    value: _voiceStepIndex >= notes.length
                        ? 1.0
                        : _stepProgress,
                    minHeight: 8,
                    borderRadius: BorderRadius.circular(8),
                    color: colors.melodic.accent,
                    backgroundColor: colors.surfaceMuted,
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),
          ],
          if (_mode == ScalePracticeMode.ear) ...[
            Text(
              'Escribe las distancias entre grados',
              style: textTheme.titleMedium,
            ),
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                HapticButton(
                  label: 'T (Tono)',
                  variant: HapticButtonVariant.tonal,
                  accentColor: pair.accent,
                  onPressed: _earVerified ? null : () => _addScaleStep('T'),
                ),
                HapticButton(
                  label: 'ST (Semitono)',
                  variant: HapticButtonVariant.tonal,
                  accentColor: pair.accent,
                  onPressed: _earVerified ? null : () => _addScaleStep('ST'),
                ),
                HapticButton(
                  label: '1½T (Tono y ½)',
                  variant: HapticButtonVariant.tonal,
                  accentColor: pair.accent,
                  onPressed: _earVerified ? null : () => _addScaleStep('1½T'),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            EditActionBar(
              onUndo: (_earVerified || _userSteps.isEmpty)
                  ? null
                  : _undoScaleStep,
              onClear: (_earVerified || _userSteps.isEmpty)
                  ? null
                  : _clearScaleSteps,
            ),
            const SizedBox(height: AppSpacing.md),
          ],
          TouchPianoKeyboard(
            startMidi: _rootMidi,
            endMidi: _rootMidi + 12,
            height: 104,
            highlightColor: pair.accent,
            highlightedMidis: _earVerified || _mode == ScalePracticeMode.voice
                ? notes.toSet()
                : const {},
            onNotePressed: (midi) => context.services.audioSynth.playPianoNote(
              midi,
              durationSec: 0.55,
            ),
          ),
        ],
      ),
      bottomAction: _mode == ScalePracticeMode.ear
          ? Row(
              children: [
                Expanded(
                  child: HapticButton(
                    label: _isPlayingGuide ? 'Pausar' : 'Escuchar escala',
                    icon: _isPlayingGuide
                        ? Icons.pause_rounded
                        : Icons.play_arrow_rounded,
                    accentColor: pair.accent,
                    onPressed: _isPlayingGuide
                        ? _pauseGuide
                        : () => _playScale(_earTarget, trackListen: true),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: _earVerified
                      ? HapticButton(
                          label: 'Siguiente',
                          icon: Icons.arrow_forward_rounded,
                          accentColor: colors.melodic.accent,
                          onPressed: () {
                            setState(_nextEarScale);
                            _playScale(_earTarget, trackListen: true);
                          },
                        )
                      : HapticButton(
                          label: 'Verificar',
                          icon: Icons.check_rounded,
                          accentColor: colors.melodic.accent,
                          onPressed:
                              _userSteps.length >= _earTarget.stepLabels.length
                              ? _verifyEarFormula
                              : null,
                        ),
                ),
              ],
            )
          : Row(
              children: [
                Expanded(
                  child: HapticButton(
                    label: _isPlayingGuide ? 'Pausar guía' : 'Oír guía',
                    icon: _isPlayingGuide
                        ? Icons.pause_rounded
                        : Icons.volume_up_rounded,
                    variant: HapticButtonVariant.tonal,
                    onPressed: _isPlayingGuide
                        ? _pauseGuide
                        : () => _playScale(_voiceScale),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: HapticButton(
                    label: _micActive ? 'Detener voz' : 'Entonar con mic',
                    icon: _micActive
                        ? Icons.mic_off_rounded
                        : Icons.mic_rounded,
                    accentColor: pair.accent,
                    onPressed: () => _setVoiceMic(!_micActive),
                  ),
                ),
              ],
            ),
    );
  }
}
