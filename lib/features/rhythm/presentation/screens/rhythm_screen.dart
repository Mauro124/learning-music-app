import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_commander/flutter_commander.dart';

import '../../../../core/audio/pcm_wav_synth.dart';
import '../../../../core/di/app_services.dart';
import '../../../../core/domain/music_module.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/edit_action_bar.dart';
import '../../../../core/widgets/haptic_button.dart';
import '../../../../core/widgets/organic_card.dart';
import '../../../../core/widgets/practice_scaffold.dart';
import '../../../calendar/presentation/commander/practice_commander.dart';
import '../../../metronome/presentation/widgets/spatial_metronome_painter.dart';
import '../../domain/rhythm_models.dart';
import '../../domain/usecases/rhythm_usecases.dart';
import '../widgets/percussion_staff_view.dart';
import '../widgets/rhythm_figure_icon.dart';

class RhythmScreen extends StatefulWidget {
  const RhythmScreen({super.key});

  @override
  State<RhythmScreen> createState() => _RhythmScreenState();
}

class _RhythmScreenState extends State<RhythmScreen> {
  final math.Random _random = math.Random();
  static const _generateDictation = GenerateRhythmDictationUseCase();
  static const _validateBars = ValidateRhythmBarsUseCase();
  static const _evaluateAttempt = EvaluateRhythmAttemptUseCase();

  MeterSignature _meter = MeterSignature.fourFour;
  RhythmDifficulty _difficulty = RhythmDifficulty.basic;
  RhythmStartType _startType = RhythmStartType.thetic;
  int _bars = 2;
  int _bpm = 76;
  bool _showBarGuide = true;

  late List<RhythmToken> _target;
  final List<RhythmToken> _userTokens = <RhythmToken>[];
  String? _validationError;
  int? _accuracyResult;
  bool _showSolution = false;
  bool _isPlaying = false;
  double? _activeQuarterOffset;
  Timer? _visualTimer;

  @override
  void initState() {
    super.initState();
    _generateNew();
  }

  @override
  void dispose() {
    _visualTimer?.cancel();
    super.dispose();
  }

  void _generateNew() {
    _visualTimer?.cancel();
    _target = _generateDictation(
      meter: _meter,
      difficulty: _difficulty,
      random: _random,
      bars: _bars,
      startType: _startType,
    );
    _userTokens.clear();
    _validationError = null;
    _accuracyResult = null;
    _showSolution = false;
    _isPlaying = false;
    _activeQuarterOffset = null;
  }

  Future<void> _stopPlayback() async {
    _visualTimer?.cancel();
    await context.services.audioSynth.stopAll();
    if (mounted) {
      setState(() {
        _isPlaying = false;
        _activeQuarterOffset = null;
      });
    }
  }

  Future<void> _playTokens(List<RhythmToken> tokens) async {
    if (_isPlaying || tokens.isEmpty || _bpm <= 0) return;
    final quarterSec = 60.0 / _bpm;
    final events = <SynthNoteEvent>[];

    for (var i = 0; i < 2; i++) {
      events.add(
        SynthNoteEvent(
          midi: 76,
          startSec: i * quarterSec,
          durationSec: 0.08,
          isPercussion: true,
          accent: i == 0,
        ),
      );
    }

    final offsetSec = 2 * quarterSec;
    var cursorQuarters = 0.0;
    for (final token in tokens) {
      if (!token.type.isRest) {
        events.add(
          SynthNoteEvent(
            midi: 72,
            startSec: offsetSec + cursorQuarters * quarterSec,
            durationSec: math.max(0.12, token.quarters * quarterSec * 0.8),
            velocity: 0.85,
          ),
        );
      }
      cursorQuarters += token.quarters;
    }

    setState(() {
      _isPlaying = true;
      _activeQuarterOffset = 0.0;
    });

    await context.services.audioSynth.playSequence(events);

    final totalQuarters = tokens.fold(0.0, (s, t) => s + t.quarters);
    final start = DateTime.now();
    _visualTimer?.cancel();
    _visualTimer = Timer.periodic(const Duration(milliseconds: 35), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      final elapsedSec =
          DateTime.now().difference(start).inMicroseconds / 1e6 - offsetSec;
      if (elapsedSec < 0) {
        setState(() => _activeQuarterOffset = 0.0);
        return;
      }
      final q = elapsedSec / quarterSec;
      if (q >= totalQuarters) {
        timer.cancel();
        setState(() {
          _isPlaying = false;
          _activeQuarterOffset = null;
        });
      } else {
        setState(() => _activeQuarterOffset = q);
      }
    });
  }

  void _addFigure(RhythmFigureType type) {
    HapticFeedback.lightImpact();
    setState(() {
      _userTokens.add(RhythmToken(type: type));
      _validationError = null;
      _accuracyResult = null;
    });
  }

  void _toggleLastDot() {
    if (_userTokens.isEmpty) return;
    HapticFeedback.lightImpact();
    final last = _userTokens.last;
    setState(() {
      _userTokens[_userTokens.length - 1] = RhythmToken(
        type: last.type,
        dotted: !last.dotted,
      );
      _validationError = null;
      _accuracyResult = null;
    });
  }

  void _undoLast() {
    if (_userTokens.isEmpty) return;
    HapticFeedback.lightImpact();
    setState(() {
      _userTokens.removeLast();
      _validationError = null;
      _accuracyResult = null;
    });
  }

  void _clearTokens() {
    if (_userTokens.isEmpty) return;
    HapticFeedback.lightImpact();
    setState(() {
      _userTokens.clear();
      _validationError = null;
      _accuracyResult = null;
    });
  }

  void _verify() {
    HapticFeedback.mediumImpact();
    final barError = _validateBars(
      _userTokens,
      _meter,
      expectedBars: _bars,
      startType: _startType,
    );
    if (barError != null) {
      setState(() {
        _validationError = barError;
        _accuracyResult = null;
      });
      return;
    }

    final accuracy = _evaluateAttempt(_target, _userTokens);
    context.dispatch<PracticeCommander>(
      LogSessionIntent(
        module: MusicModule.rhythm,
        minutes: 4,
        accuracyPercent: accuracy,
      ),
    );
    setState(() {
      _validationError = null;
      _accuracyResult = accuracy;
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final textTheme = Theme.of(context).textTheme;
    final pair = colors.forModule(MusicModule.rhythm);

    final barCap = _meter.barDurationInQuarters;
    final totalQuarters = _userTokens.fold(0.0, (s, t) => s + t.quarters);
    final currentBarNum = ((totalQuarters / barCap).floor() + 1).clamp(
      1,
      _bars,
    );

    return PracticeScaffold(
      module: MusicModule.rhythm,
      settingsTitle: 'Ajustes de Dictado Rítmico',
      settingsSubtitle: 'Métrica, compases, comienzo, nivel y tempo.',
      settingsBuilder: (sheetContext) => StatefulBuilder(
        builder: (context, setSheetState) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Compás', style: textTheme.titleMedium),
              const SizedBox(height: AppSpacing.sm),
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: MeterSignature.values.map((m) {
                  return ChoiceChip(
                    label: Text(m.label),
                    selected: m == _meter,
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
              const SizedBox(height: AppSpacing.lg),
              Text('Cantidad de compases', style: textTheme.titleMedium),
              const SizedBox(height: AppSpacing.sm),
              Wrap(
                spacing: AppSpacing.sm,
                children: [2, 3, 4].map((count) {
                  return ChoiceChip(
                    label: Text('$count compases'),
                    selected: _bars == count,
                    onSelected: (_) {
                      setState(() {
                        _bars = count;
                        _generateNew();
                      });
                      setSheetState(() {});
                    },
                  );
                }).toList(),
              ),
              const SizedBox(height: AppSpacing.lg),
              Text('Comienzo', style: textTheme.titleMedium),
              const SizedBox(height: AppSpacing.sm),
              Wrap(
                spacing: AppSpacing.sm,
                children: RhythmStartType.values.map((s) {
                  return ChoiceChip(
                    label: Text(s.label),
                    selected: _startType == s,
                    onSelected: (_) {
                      setState(() {
                        _startType = s;
                        _generateNew();
                      });
                      setSheetState(() {});
                    },
                  );
                }).toList(),
              ),
              const SizedBox(height: AppSpacing.lg),
              Text('Nivel', style: textTheme.titleMedium),
              const SizedBox(height: AppSpacing.sm),
              Wrap(
                spacing: AppSpacing.sm,
                children: RhythmDifficulty.values.map((d) {
                  return ChoiceChip(
                    label: Text(d.label),
                    selected: _difficulty == d,
                    onSelected: (_) {
                      setState(() {
                        _difficulty = d;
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
                title: const Text('Mostrar guía de compás y pulso'),
                value: _showBarGuide,
                onChanged: (val) {
                  setState(() => _showBarGuide = val);
                  setSheetState(() {});
                },
              ),
              const SizedBox(height: AppSpacing.sm),
              Text('Tempo: $_bpm BPM', style: textTheme.titleMedium),
              Slider(
                value: _bpm.toDouble(),
                min: 0,
                max: 160,
                activeColor: pair.accent,
                onChanged: (v) {
                  setState(() => _bpm = v.round());
                  setSheetState(() {});
                },
              ),
            ],
          );
        },
      ),
      body: ListView(
        children: [
          if (_showBarGuide)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.md),
              child: OrganicCard(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: AppSpacing.sm,
                ),
                backgroundColor: pair.surface,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Flexible(
                      child: Text(
                        'Compás $currentBarNum de $_bars · ${_startType.label}',
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.titleMedium?.copyWith(
                          color: pair.accent,
                        ),
                      ),
                    ),
                    Text(
                      '${totalQuarters.toStringAsFixed(totalQuarters % 1 == 0 ? 0 : 1)} / ${(_bars * barCap).toStringAsFixed((_bars * barCap) % 1 == 0 ? 0 : 1)} negras',
                      style: textTheme.labelLarge,
                    ),
                  ],
                ),
              ),
            ),
          OrganicCard(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _showSolution
                      ? 'Solución ($_bars compases)'
                      : 'Toca una figura para borrarla',
                  style: textTheme.bodySmall,
                ),
                const SizedBox(height: AppSpacing.xs),
                PercussionStaffView(
                  meter: _meter,
                  bars: _bars,
                  hasAnacrusis: _startType == RhythmStartType.anacrusis,
                  voices: [_showSolution ? _target : _userTokens],
                  lineColor: colors.inkPrimary,
                  noteColor: pair.accent,
                  activeQuarterOffset: _activeQuarterOffset,
                  onTapToken: _showSolution
                      ? null
                      : (_, idx) {
                          HapticFeedback.lightImpact();
                          setState(() {
                            _userTokens.removeAt(idx);
                            _validationError = null;
                            _accuracyResult = null;
                          });
                        },
                ),
              ],
            ),
          ),
          if (_validationError != null) ...[
            const SizedBox(height: AppSpacing.sm),
            OrganicCard(
              backgroundColor: pair.surface,
              borderColor: pair.accent,
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Row(
                children: [
                  Icon(Icons.error_outline_rounded, color: pair.accent),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      _validationError!,
                      style: textTheme.bodyMedium?.copyWith(
                        color: colors.inkPrimary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          if (_accuracyResult != null) ...[
            const SizedBox(height: AppSpacing.sm),
            OrganicCard(
              backgroundColor: colors.melodic.surface,
              borderColor: colors.melodic.accent,
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Text(
                'Precisión: $_accuracyResult%. Puedes tocar "Ver solución" para comparar.',
                style: textTheme.titleMedium?.copyWith(
                  color: colors.melodic.accent,
                ),
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.md),
          Text('Figuras y silencios', style: textTheme.titleMedium),
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              ...RhythmFigureType.values.map((fig) {
                return Semantics(
                  button: true,
                  label: fig.label,
                  child: OrganicCard(
                    padding: const EdgeInsets.all(10),
                    borderRadius: 16,
                    onTap: () => _addFigure(fig),
                    child: RhythmFigureIcon(
                      type: fig,
                      color: colors.inkPrimary,
                      size: 34,
                    ),
                  ),
                );
              }),
              Semantics(
                button: true,
                label: 'Puntillo',
                child: OrganicCard(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  borderRadius: 16,
                  backgroundColor: pair.surface,
                  onTap: _userTokens.isNotEmpty ? _toggleLastDot : null,
                  child: SizedBox(
                    height: 34,
                    child: Center(
                      child: Text(
                        '•',
                        style: textTheme.headlineMedium?.copyWith(
                          color: pair.accent,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          EditActionBar(
            onUndo: _userTokens.isNotEmpty ? _undoLast : null,
            onClear: _userTokens.isNotEmpty ? _clearTokens : null,
          ),
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              HapticButton(
                label: 'Escuchar mi ritmo',
                icon: Icons.hearing_rounded,
                variant: HapticButtonVariant.tonal,
                onPressed: _userTokens.isNotEmpty
                    ? () => _playTokens(_userTokens)
                    : null,
              ),
              HapticButton(
                label: _showSolution ? 'Ocultar solución' : 'Ver solución',
                icon: Icons.visibility_outlined,
                variant: HapticButtonVariant.ghost,
                onPressed: () => setState(() => _showSolution = !_showSolution),
              ),
              HapticButton(
                label: 'Nuevo',
                icon: Icons.refresh_rounded,
                variant: HapticButtonVariant.ghost,
                onPressed: () => setState(_generateNew),
              ),
            ],
          ),
        ],
      ),
      bottomAction: Row(
        children: [
          Expanded(
            child: HapticButton(
              label: _isPlaying ? 'Pausar' : 'Escuchar dictado',
              icon: _isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
              accentColor: pair.accent,
              onPressed: _isPlaying
                  ? _stopPlayback
                  : () => _playTokens(_target),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: HapticButton(
              label: 'Verificar',
              icon: Icons.check_rounded,
              accentColor: colors.melodic.accent,
              haptic: HapticIntensity.medium,
              onPressed: _verify,
            ),
          ),
        ],
      ),
    );
  }
}
