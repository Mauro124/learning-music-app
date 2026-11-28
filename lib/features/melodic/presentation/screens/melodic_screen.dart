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
import '../../../../core/widgets/edit_action_bar.dart';
import '../../../../core/widgets/haptic_button.dart';
import '../../../../core/widgets/organic_card.dart';
import '../../../../core/widgets/practice_scaffold.dart';
import '../../../calendar/presentation/commander/practice_commander.dart';
import '../../domain/melodic_models.dart';
import '../../domain/usecases/melodic_usecases.dart';
import '../widgets/grand_staff_painter.dart';
import '../widgets/touch_piano_keyboard.dart';

enum MelodicPracticeMode { progressive, custom }

enum _MelodicCheckState { idle, passed, failed }

class MelodicScreen extends StatefulWidget {
  const MelodicScreen({super.key});

  @override
  State<MelodicScreen> createState() => _MelodicScreenState();
}

class _MelodicScreenState extends State<MelodicScreen> {
  final math.Random _random = math.Random();
  static const _generateDictation = GenerateMelodicDictationUseCase();
  static const _evaluateAttempt = EvaluateMelodicAttemptUseCase();

  final MelodicPracticeMode _mode = MelodicPracticeMode.progressive;
  int _level = 1;

  // Parámetros activos (en modo progresivo se derivan de MelodicProgressiveSpec)
  MusicalKey _key = MusicalKey.cMajor;
  int _voiceCount = 1;
  MeterSignature _meter = MeterSignature.twoFour;
  int _bars = 2;
  bool _showBarLines = true;
  MelodicMaxLeap _maxLeap = MelodicMaxLeap.stepwise;
  int _bpm = 72;
  bool _composeFreely = false;

  int _editingVoice = 0;
  bool _muteInputAudio = false;
  int? _lastDrawnBeat;
  int? _lastDrawnMidi;

  late MelodicDictation _dictation;
  late List<List<int?>> _userVoices;
  _MelodicCheckState _checkState = _MelodicCheckState.idle;
  int _correctCount = 0;
  int _totalCount = 0;
  bool _showSolution = false;
  bool _isPlaying = false;
  int _activeBeat = -1;
  Timer? _beatTimer;
  Timer? _nextLevelTimer;

  int get _totalBeats => _meter.beatsPerBar * _bars;

  @override
  void initState() {
    super.initState();
    _applyProgressiveSpec();
    _generateNew();
  }

  @override
  void dispose() {
    _beatTimer?.cancel();
    _nextLevelTimer?.cancel();
    super.dispose();
  }

  void _applyProgressiveSpec() {
    final spec = MelodicProgressiveSpec.forLevel(_level);
    _key = spec.key;
    _voiceCount = spec.voiceCount;
    _meter = spec.meter;
    _bars = spec.bars;
    _maxLeap = spec.maxLeap;
    _showBarLines = spec.showBarLines;
    _composeFreely = false;
  }

  void _setShowSolution(bool targetVisible) {
    setState(() => _showSolution = targetVisible);
  }

  void _generateNew() {
    _beatTimer?.cancel();
    _nextLevelTimer?.cancel();
    if (_mode == MelodicPracticeMode.progressive) {
      _applyProgressiveSpec();
    }
    _dictation = _generateDictation(
      key: _key,
      voiceCount: _voiceCount,
      meter: _meter,
      bars: _bars,
      maxLeap: _maxLeap,
      random: _random,
    );
    _userVoices = List<List<int?>>.generate(
      _voiceCount,
      (_) => List<int?>.filled(_totalBeats, null),
    );
    _editingVoice = 0;
    _checkState = _MelodicCheckState.idle;
    _showSolution = false;
    _activeBeat = -1;
    _isPlaying = false;
    _lastDrawnBeat = null;
    _lastDrawnMidi = null;
  }

  Future<void> _playTonicReference() async {
    final root = 60 + _key.tonicPc;
    final third = root + (_key.isMinor ? 3 : 4);
    final fifth = root + 7;
    await context.services.audioSynth.playSequence([
      SynthNoteEvent(midi: root, startSec: 0.0, durationSec: 0.8),
      SynthNoteEvent(midi: third, startSec: 0.15, durationSec: 0.65),
      SynthNoteEvent(midi: fifth, startSec: 0.30, durationSec: 0.55),
    ]);
  }

  Future<void> _stopPlayback() async {
    _beatTimer?.cancel();
    await context.services.audioSynth.stopAll();
    if (mounted) {
      setState(() {
        _isPlaying = false;
        _activeBeat = -1;
      });
    }
  }

  Future<void> _playVoices({int? onlyVoiceIndex}) async {
    if (_bpm <= 0) return;
    final beatSec = 60.0 / _bpm;
    final events = <SynthNoteEvent>[];
    final totalBeats = _totalBeats;

    for (var v = 0; v < _voiceCount; v++) {
      if (onlyVoiceIndex != null && v != onlyVoiceIndex) continue;
      if (_composeFreely) {
        final line = _userVoices[v];
        for (var b = 0; b < line.length; b++) {
          final midi = line[b];
          if (midi == null) continue;
          events.add(
            SynthNoteEvent(
              midi: midi,
              startSec: b * beatSec,
              durationSec: beatSec * 0.92,
              velocity: 0.78,
            ),
          );
        }
      } else {
        final line = _dictation.voicesMidi[v];
        for (var b = 0; b < line.length; b++) {
          events.add(
            SynthNoteEvent(
              midi: line[b],
              startSec: b * beatSec,
              durationSec: beatSec * 0.92,
              velocity: 0.78,
            ),
          );
        }
      }
    }

    if (events.isEmpty) return;

    setState(() {
      _isPlaying = true;
      _activeBeat = 0;
    });
    await context.services.audioSynth.playSequence(events);

    _beatTimer?.cancel();
    var current = 0;
    _beatTimer = Timer.periodic(
      Duration(milliseconds: (beatSec * 1000).round()),
      (timer) {
        current++;
        if (!mounted || current >= totalBeats) {
          timer.cancel();
          if (mounted) {
            setState(() {
              _isPlaying = false;
              _activeBeat = -1;
            });
          }
        } else {
          setState(() => _activeBeat = current);
        }
      },
    );
  }

  void _enterNote(int midi) {
    if (!_muteInputAudio) {
      context.services.audioSynth.playPianoNote(midi, durationSec: 0.45);
    }
    final line = _userVoices[_editingVoice];
    final emptyIdx = line.indexWhere((n) => n == null);
    if (emptyIdx == -1) return;
    setState(() {
      line[emptyIdx] = midi;
      _checkState = _MelodicCheckState.idle;
    });
  }

  void _setNoteAtBeat(int beatIndex, int midi) {
    if (_lastDrawnBeat == beatIndex && _lastDrawnMidi == midi) return;
    _lastDrawnBeat = beatIndex;
    _lastDrawnMidi = midi;

    HapticFeedback.lightImpact();
    if (!_muteInputAudio) {
      context.services.audioSynth.playPianoNote(midi, durationSec: 0.45);
    }
    setState(() {
      _userVoices[_editingVoice][beatIndex] = midi;
      _checkState = _MelodicCheckState.idle;
    });
  }

  void _undoNote() {
    HapticFeedback.lightImpact();
    final line = _userVoices[_editingVoice];
    for (var i = line.length - 1; i >= 0; i--) {
      if (line[i] != null) {
        setState(() {
          line[i] = null;
          _checkState = _MelodicCheckState.idle;
        });
        break;
      }
    }
  }

  void _clearCurrentVoice() {
    HapticFeedback.lightImpact();
    setState(() {
      _userVoices[_editingVoice] = List<int?>.filled(_totalBeats, null);
      _checkState = _MelodicCheckState.idle;
      _lastDrawnBeat = null;
      _lastDrawnMidi = null;
    });
  }

  void _retryAttempt() {
    HapticFeedback.lightImpact();
    setState(() {
      _userVoices = List<List<int?>>.generate(
        _voiceCount,
        (_) => List<int?>.filled(_totalBeats, null),
      );
      _checkState = _MelodicCheckState.idle;
      _showSolution = false;
      _lastDrawnBeat = null;
      _lastDrawnMidi = null;
    });
  }

  void _verify() {
    HapticFeedback.mediumImpact();
    if (_composeFreely) {
      context.services.audioSynth.playCheckChime();
      context.dispatch<PracticeCommander>(
        const LogSessionIntent(
          module: MusicModule.melodic,
          minutes: 5,
          accuracyPercent: 100,
        ),
      );
      setState(() {
        _correctCount = _totalBeats;
        _totalCount = _totalBeats;
        _checkState = _MelodicCheckState.passed;
      });
      return;
    }

    final eval = _evaluateAttempt(target: _dictation, userVoices: _userVoices);
    context.dispatch<PracticeCommander>(
      LogSessionIntent(
        module: MusicModule.melodic,
        minutes: 6,
        accuracyPercent: eval.accuracyPercent,
      ),
    );

    if (eval.passed) {
      context.services.audioSynth.playCheckChime();
      setState(() {
        _correctCount = eval.correct;
        _totalCount = eval.total;
        _checkState = _MelodicCheckState.passed;
      });
      if (_mode == MelodicPracticeMode.progressive) {
        _nextLevelTimer?.cancel();
        _nextLevelTimer = Timer(const Duration(milliseconds: 1100), () {
          if (!mounted) return;
          setState(() {
            _level++;
            _generateNew();
          });
        });
      }
    } else {
      setState(() {
        _correctCount = eval.correct;
        _totalCount = eval.total;
        _checkState = _MelodicCheckState.failed;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final textTheme = Theme.of(context).textTheme;
    final pair = colors.forModule(MusicModule.melodic);
    final voiceColors = <Color>[
      colors.melodic.accent,
      colors.intervalsAndChords.accent,
      colors.intonationAndScales.accent,
    ];

    final displayedVoices = _showSolution
        ? _dictation.voicesMidi
              .map((line) => line.map<int?>((m) => m).toList())
              .toList()
        : _userVoices;

    final progressiveSpec = _mode == MelodicPracticeMode.progressive
        ? MelodicProgressiveSpec.forLevel(_level)
        : null;

    return PracticeScaffold(
      module: MusicModule.melodic,
      settingsTitle: 'Ajustes de Dictado Melódico',
      settingsSubtitle: _mode == MelodicPracticeMode.progressive
          ? 'Modo Progresivo gestiona la dificultad por nivel.'
          : 'Voces, métrica, compases, 24 tonalidades, saltos y composición.',
      settingsBuilder: (sheetContext) => StatefulBuilder(
        builder: (context, setSheetState) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (_mode == MelodicPracticeMode.progressive) ...[
                OrganicCard(
                  backgroundColor: colors.melodic.surface,
                  borderColor: colors.melodic.accent.withValues(alpha: 0.4),
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: Text(
                    'Modo Progresivo (Nivel $_level): la dificultad avanza automáticamente con cada nivel.',
                    style: textTheme.bodyMedium,
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
              ] else ...[
                Text('Voces', style: textTheme.titleMedium),
                const SizedBox(height: AppSpacing.sm),
                Wrap(
                  spacing: AppSpacing.sm,
                  children: [1, 2, 3].map((v) {
                    return ChoiceChip(
                      label: Text('$v ${v == 1 ? "voz" : "voces"}'),
                      selected: _voiceCount == v,
                      onSelected: (_) {
                        setState(() {
                          _voiceCount = v;
                          _generateNew();
                        });
                        setSheetState(() {});
                      },
                    );
                  }).toList(),
                ),
                const SizedBox(height: AppSpacing.lg),
                Text('Métrica', style: textTheme.titleMedium),
                const SizedBox(height: AppSpacing.sm),
                Wrap(
                  spacing: AppSpacing.xs,
                  runSpacing: AppSpacing.xs,
                  children: MeterSignature.values.map((m) {
                    return ChoiceChip(
                      label: Text(
                        '${m.label} (${m.isCompound ? "Comp." : "Simple"})',
                      ),
                      selected: _meter == m,
                      onSelected: (_) {
                        setState(() {
                          _meter = m;
                          _generateNew();
                        });
                        setSheetState(() {});
                      },
                    );
                  }).toList(),
                ),
                const SizedBox(height: AppSpacing.sm),
                SwitchListTile.adaptive(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Mostrar barras de compás y métrica'),
                  subtitle: const Text(
                    'Desactívalo para dictado libre sin divisoria de compás',
                  ),
                  value: _showBarLines,
                  onChanged: (val) {
                    setState(() => _showBarLines = val);
                    setSheetState(() {});
                  },
                ),
                const SizedBox(height: AppSpacing.md),
                Text('Cantidad de compases', style: textTheme.titleMedium),
                const SizedBox(height: AppSpacing.sm),
                Wrap(
                  spacing: AppSpacing.sm,
                  children: [1, 2, 3, 4].map((b) {
                    return ChoiceChip(
                      label: Text('$b ${b == 1 ? "compás" : "compases"}'),
                      selected: _bars == b,
                      onSelected: (_) {
                        setState(() {
                          _bars = b;
                          _generateNew();
                        });
                        setSheetState(() {});
                      },
                    );
                  }).toList(),
                ),
                const SizedBox(height: AppSpacing.lg),
                Text('Saltos melódicos', style: textTheme.titleMedium),
                const SizedBox(height: AppSpacing.sm),
                Wrap(
                  spacing: AppSpacing.xs,
                  runSpacing: AppSpacing.xs,
                  children: MelodicMaxLeap.values.map((leap) {
                    return ChoiceChip(
                      label: Text(leap.label),
                      selected: _maxLeap == leap,
                      onSelected: (_) {
                        setState(() {
                          _maxLeap = leap;
                          _generateNew();
                        });
                        setSheetState(() {});
                      },
                    );
                  }).toList(),
                ),
                const SizedBox(height: AppSpacing.lg),
                Text('Tonalidades Mayores', style: textTheme.titleMedium),
                const SizedBox(height: AppSpacing.sm),
                Wrap(
                  spacing: AppSpacing.xs,
                  runSpacing: AppSpacing.xs,
                  children: MusicalKey.majorKeys.map((k) {
                    return ChoiceChip(
                      label: Text(k.label),
                      selected: _key == k,
                      onSelected: (_) {
                        setState(() {
                          _key = k;
                          _generateNew();
                        });
                        setSheetState(() {});
                      },
                    );
                  }).toList(),
                ),
                const SizedBox(height: AppSpacing.md),
                Text('Tonalidades Menores', style: textTheme.titleMedium),
                const SizedBox(height: AppSpacing.sm),
                Wrap(
                  spacing: AppSpacing.xs,
                  runSpacing: AppSpacing.xs,
                  children: MusicalKey.minorKeys.map((k) {
                    return ChoiceChip(
                      label: Text(k.label),
                      selected: _key == k,
                      onSelected: (_) {
                        setState(() {
                          _key = k;
                          _generateNew();
                        });
                        setSheetState(() {});
                      },
                    );
                  }).toList(),
                ),
                const SizedBox(height: AppSpacing.md),
                SwitchListTile.adaptive(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Componer libremente'),
                  subtitle: const Text(
                    'Dibuja tu propia línea melódica en el pentagrama y escúchala',
                  ),
                  value: _composeFreely,
                  onChanged: (val) {
                    setState(() {
                      _composeFreely = val;
                      _checkState = _MelodicCheckState.idle;
                      _showSolution = false;
                    });
                    setSheetState(() {});
                  },
                ),
              ],
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                title: const Text('Sin sonido al escribir notas'),
                subtitle: const Text(
                  'Desactiva la escucha previa al tocar el pentagrama o piano',
                ),
                value: _muteInputAudio,
                onChanged: (val) {
                  setState(() => _muteInputAudio = val);
                  setSheetState(() {});
                },
              ),
              const SizedBox(height: AppSpacing.sm),
              Text('Tempo: $_bpm BPM', style: textTheme.titleMedium),
              Slider(
                value: _bpm.toDouble(),
                min: 0,
                max: 140,
                activeColor: pair.accent,
                onChanged: (val) {
                  setState(() => _bpm = val.round());
                  setSheetState(() {});
                },
              ),
            ],
          );
        },
      ),
      body: ListView(
        children: [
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
                        _mode == MelodicPracticeMode.progressive
                            ? 'Nivel $_level · ${_key.label}'
                            : (_composeFreely
                                  ? 'Composición libre · ${_key.label}'
                                  : '${_key.label} · ${_meter.label} · $_bars ${_bars == 1 ? "compás" : "compases"}'),
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.titleMedium,
                      ),
                    ),
                    TextButton.icon(
                      onPressed: _playTonicReference,
                      icon: const Icon(Icons.campaign_rounded, size: 18),
                      label: const Text('Tónica'),
                    ),
                  ],
                ),
                Text(
                  progressiveSpec != null
                      ? progressiveSpec.description
                      : 'Toca o desliza el dedo sobre el pentagrama, o usa el piano.',
                  style: textTheme.bodySmall,
                ),
                const SizedBox(height: AppSpacing.xs),
                GrandStaffView(
                  voiceCount: _voiceCount,
                  beats: _totalBeats,
                  voicesMidi: displayedVoices,
                  voiceColors: voiceColors,
                  staffLineColor: colors.border,
                  clefColor: colors.inkPrimary,
                  activeBeat: _activeBeat,
                  musicalKey: _key,
                  meter: _meter,
                  bars: _bars,
                  showBarLines: _showBarLines,
                  onNoteTapped: _showSolution ? null : _setNoteAtBeat,
                  height: _bars > 2
                      ? (_voiceCount > 1 ? 330 : 240)
                      : (_voiceCount > 1 ? 198 : 136),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xs,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              ...List.generate(_voiceCount, (v) {
                final label = switch (v) {
                  0 => 'Voz 1 (Aguda)',
                  1 => 'Voz 2 (Media)',
                  _ => 'Voz 3 (Grave)',
                };
                return ChoiceChip(
                  label: Text(label),
                  selected: _editingVoice == v,
                  selectedColor: voiceColors[v].withValues(alpha: 0.25),
                  onSelected: (_) {
                    setState(() => _editingVoice = v);
                    if (!_composeFreely) {
                      _playVoices(onlyVoiceIndex: v);
                    }
                  },
                );
              }),
              FilterChip(
                label: const Text('Silenciar'),
                selected: _muteInputAudio,
                onSelected: (val) => setState(() => _muteInputAudio = val),
              ),
              if (!_composeFreely)
                ActionChip(
                  avatar: const Icon(Icons.refresh_rounded, size: 16),
                  label: const Text('Nuevo'),
                  onPressed: () => setState(_generateNew),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          EditActionBar(onUndo: _undoNote, onClear: _clearCurrentVoice),
          const SizedBox(height: AppSpacing.sm),
          TouchPianoKeyboard(
            startMidi: 48,
            endMidi: 79,
            highlightColor: voiceColors[_editingVoice],
            onNotePressed: _enterNote,
          ),
          if (_checkState == _MelodicCheckState.passed) ...[
            const SizedBox(height: AppSpacing.md),
            OrganicCard(
              backgroundColor: colors.melodic.surface,
              borderColor: colors.melodic.accent,
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Row(
                children: [
                  Icon(
                    Icons.check_circle_rounded,
                    color: colors.melodic.accent,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      _composeFreely
                          ? '¡Composición registrada!'
                          : (_mode == MelodicPracticeMode.progressive
                                ? '¡Perfecto! Pasando al nivel ${_level + 1}...'
                                : '¡Excelente! $_correctCount/$_totalCount notas acertadas.'),
                      style: textTheme.titleMedium?.copyWith(
                        color: colors.melodic.accent,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          if (_checkState == _MelodicCheckState.failed) ...[
            const SizedBox(height: AppSpacing.md),
            OrganicCard(
              backgroundColor: colors.rhythmAndMetronome.surface,
              borderColor: colors.rhythmAndMetronome.accent,
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Algo no es correcto ($_correctCount/$_totalCount notas acertadas).',
                    style: textTheme.titleMedium?.copyWith(
                      color: colors.rhythmAndMetronome.accent,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Wrap(
                    spacing: AppSpacing.sm,
                    runSpacing: AppSpacing.sm,
                    children: [
                      HapticButton(
                        label: _showSolution
                            ? 'Ocultar solución'
                            : 'Ver solución',
                        icon: Icons.visibility_outlined,
                        variant: HapticButtonVariant.tonal,
                        onPressed: () => _setShowSolution(!_showSolution),
                      ),
                      HapticButton(
                        label: 'Intentar nuevamente',
                        icon: Icons.replay_rounded,
                        accentColor: colors.rhythmAndMetronome.accent,
                        onPressed: _retryAttempt,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
      bottomAction: Row(
        children: [
          Expanded(
            child: HapticButton(
              label: _isPlaying ? 'Pausar' : 'Escuchar',
              icon: _isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
              accentColor: pair.accent,
              onPressed: _isPlaying ? _stopPlayback : () => _playVoices(),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: HapticButton(
              label: _composeFreely ? 'Guardar' : 'Verificar',
              icon: Icons.check_rounded,
              accentColor: colors.rhythmAndMetronome.accent,
              haptic: HapticIntensity.medium,
              onPressed: _verify,
            ),
          ),
        ],
      ),
    );
  }
}
