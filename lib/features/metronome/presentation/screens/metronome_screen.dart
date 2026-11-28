import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';

import '../../../../core/di/app_services.dart';
import '../../../../core/domain/music_module.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/haptic_button.dart';
import '../../../../core/widgets/organic_card.dart';
import '../../../../core/widgets/practice_scaffold.dart';
import '../widgets/spatial_metronome_painter.dart';

enum MetronomeVisualMode {
  spatial('Marcación espacial'),
  pulseLight('Solo luz'),
  graphicBars('Gráfico');

  const MetronomeVisualMode(this.label);
  final String label;
}

class MetronomeScreen extends StatefulWidget {
  const MetronomeScreen({super.key});

  @override
  State<MetronomeScreen> createState() => _MetronomeScreenState();
}

class _MetronomeScreenState extends State<MetronomeScreen>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  final List<DateTime> _tapHistory = <DateTime>[];

  MeterSignature _meter = MeterSignature.fourFour;
  MetronomeVisualMode _visualMode = MetronomeVisualMode.spatial;
  int _bpm = 84;
  bool _isPlaying = false;
  bool _accentFirstBeat = true;
  bool _audibleSubdivision = false;

  int _currentBeat = 0;
  int _currentSubdivision = 0;
  double _beatProgress = 0.0;

  Duration _lastElapsed = Duration.zero;
  double _totalBeatPhase = 0.0;
  int _lastTriggeredBeatIndex = -1;
  int _lastTriggeredSubIndex = -1;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_onTick);
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  void _onTick(Duration elapsed) {
    if (!_isPlaying) return;

    final dtSec = (elapsed - _lastElapsed).inMicroseconds / 1000000.0;
    _lastElapsed = elapsed;
    if (dtSec <= 0 || dtSec > 0.25 || _bpm <= 0) return;

    _totalBeatPhase += dtSec * (_bpm / 60.0);
    final globalBeatIndex = _totalBeatPhase.floor();
    final progress = _totalBeatPhase - globalBeatIndex;
    final beatInBar = globalBeatIndex % _meter.beatsPerBar;

    final subCount = _meter.subdivisionsPerBeat;
    final subInBeat = (progress * subCount).floor().clamp(0, subCount - 1);
    final globalSubIndex = globalBeatIndex * subCount + subInBeat;

    if (globalBeatIndex != _lastTriggeredBeatIndex) {
      _lastTriggeredBeatIndex = globalBeatIndex;
      _lastTriggeredSubIndex = globalSubIndex;
      final isAccent = _accentFirstBeat && beatInBar == 0;
      context.services.audioSynth.playWoodblock(accent: isAccent);
      HapticFeedback.lightImpact();
    } else if (_audibleSubdivision &&
        globalSubIndex != _lastTriggeredSubIndex) {
      _lastTriggeredSubIndex = globalSubIndex;
      context.services.audioSynth.playWoodblock(
        accent: false,
        subdivision: true,
      );
    }

    setState(() {
      _currentBeat = beatInBar;
      _beatProgress = progress;
      _currentSubdivision = subInBeat;
    });
  }

  void _setPlaying(bool targetPlaying) {
    if (_isPlaying == targetPlaying) return;
    if (targetPlaying) {
      _lastElapsed = Duration.zero;
      _totalBeatPhase = 0.0;
      _lastTriggeredBeatIndex = -1;
      _lastTriggeredSubIndex = -1;
      _currentBeat = 0;
      _currentSubdivision = 0;
      _beatProgress = 0;
      _ticker.start();
    } else {
      _ticker.stop();
    }
    setState(() {
      _isPlaying = targetPlaying;
    });
  }

  void _handleTapTempo() {
    HapticFeedback.lightImpact();
    final now = DateTime.now();
    if (_tapHistory.isNotEmpty &&
        now.difference(_tapHistory.last).inMilliseconds > 2000) {
      _tapHistory.clear();
    }
    _tapHistory.add(now);
    if (_tapHistory.length > 5) {
      _tapHistory.removeAt(0);
    }
    if (_tapHistory.length >= 2) {
      var totalMs = 0;
      for (var i = 1; i < _tapHistory.length; i++) {
        totalMs += _tapHistory[i].difference(_tapHistory[i - 1]).inMilliseconds;
      }
      final avgMs = totalMs / (_tapHistory.length - 1);
      if (avgMs > 0) {
        final calculated = (60000.0 / avgMs).round().clamp(0, 200);
        setState(() => _bpm = calculated);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final textTheme = Theme.of(context).textTheme;
    final pair = colors.forModule(MusicModule.metronome);

    return PracticeScaffold(
      module: MusicModule.metronome,
      settingsTitle: 'Ajustes de Metrónomo',
      settingsSubtitle: 'Subdivisión, acento y estilo visual.',
      settingsBuilder: (sheetContext) => StatefulBuilder(
        builder: (context, setSheetState) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Visualización', style: textTheme.titleMedium),
              const SizedBox(height: AppSpacing.sm),
              Wrap(
                spacing: AppSpacing.sm,
                children: MetronomeVisualMode.values.map((v) {
                  return ChoiceChip(
                    label: Text(v.label),
                    selected: _visualMode == v,
                    onSelected: (_) {
                      setState(() => _visualMode = v);
                      setSheetState(() {});
                    },
                  );
                }).toList(),
              ),
              const SizedBox(height: AppSpacing.lg),
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                title: const Text('Acentuar primer tiempo'),
                value: _accentFirstBeat,
                onChanged: (val) {
                  setState(() => _accentFirstBeat = val);
                  setSheetState(() {});
                },
              ),
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                title: Text(
                  _meter.isCompound
                      ? 'Subdivisión ternaria audible'
                      : 'Subdivisión binaria audible',
                ),
                value: _audibleSubdivision,
                onChanged: (val) {
                  setState(() => _audibleSubdivision = val);
                  setSheetState(() {});
                },
              ),
            ],
          );
        },
      ),
      body: ListView(
        children: [
          // Cambio de métrica y modo visual directo en pantalla
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: MeterSignature.values.map((m) {
                return Padding(
                  padding: const EdgeInsets.only(right: AppSpacing.xs),
                  child: ChoiceChip(
                    label: Text(m.label),
                    selected: m == _meter,
                    onSelected: (_) {
                      HapticFeedback.lightImpact();
                      setState(() {
                        _meter = m;
                        _currentBeat = 0;
                      });
                    },
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Wrap(
            spacing: AppSpacing.xs,
            children: MetronomeVisualMode.values.map((mode) {
              return ChoiceChip(
                label: Text(mode.label),
                selected: _visualMode == mode,
                onSelected: (_) => setState(() => _visualMode = mode),
              );
            }).toList(),
          ),
          const SizedBox(height: AppSpacing.sm),
          OrganicCard(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.md,
            ),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Flexible(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: pair.surface,
                          borderRadius: BorderRadius.circular(AppRadius.pill),
                        ),
                        child: Text(
                          '${_meter.label} · ${_meter.isCompound ? "Ternario" : "Binario"}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.labelLarge?.copyWith(
                            color: pair.accent,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Text(
                      '$_bpm BPM',
                      style: AppTypography.tabular(
                        textTheme.headlineMedium ?? const TextStyle(),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                if (_visualMode == MetronomeVisualMode.spatial)
                  SpatialMetronomeCanvas(
                    meter: _meter,
                    currentBeat: _currentBeat,
                    beatProgress: _beatProgress,
                    currentSubdivision: _currentSubdivision,
                    isPlaying: _isPlaying,
                    accentColor: pair.accent,
                    trackColor: colors.border,
                    inkColor: colors.inkPrimary,
                    height: 205,
                  )
                else if (_visualMode == MetronomeVisualMode.pulseLight)
                  SizedBox(
                    height: 205,
                    child: Center(
                      child: _PulseLightIndicator(
                        isPlaying: _isPlaying,
                        isAccentBeat: _currentBeat == 0,
                        beatProgress: _beatProgress,
                        currentBeat: _currentBeat,
                        accentColor: pair.accent,
                        trackColor: colors.border,
                      ),
                    ),
                  )
                else
                  SizedBox(
                    height: 205,
                    child: Center(
                      child: _GraphicBarsIndicator(
                        beatsPerBar: _meter.beatsPerBar,
                        currentBeat: _currentBeat,
                        isPlaying: _isPlaying,
                        accentColor: pair.accent,
                        trackColor: colors.surfaceMuted,
                        borderColor: colors.border,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          OrganicCard(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              children: [
                Row(
                  children: [
                    IconButton.filledTonal(
                      tooltip: 'Reducir BPM',
                      onPressed: () {
                        HapticFeedback.lightImpact();
                        setState(() => _bpm = (_bpm - 2).clamp(0, 200));
                      },
                      icon: const Icon(Icons.remove_rounded),
                    ),
                    Expanded(
                      child: Slider(
                        value: _bpm.toDouble(),
                        min: 0,
                        max: 200,
                        activeColor: pair.accent,
                        onChanged: (v) {
                          setState(() => _bpm = v.round());
                        },
                      ),
                    ),
                    IconButton.filledTonal(
                      tooltip: 'Aumentar BPM',
                      onPressed: () {
                        HapticFeedback.lightImpact();
                        setState(() => _bpm = (_bpm + 2).clamp(0, 200));
                      },
                      icon: const Icon(Icons.add_rounded),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                Semantics(
                  button: true,
                  label: 'Marcar pulso',
                  child: InkWell(
                    onTap: _handleTapTempo,
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                    child: Container(
                      width: 88,
                      height: 88,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: pair.surface,
                        border: Border.all(
                          color: pair.accent.withValues(alpha: 0.45),
                          width: 2,
                        ),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.touch_app_rounded, color: pair.accent),
                          const SizedBox(height: 2),
                          Text(
                            'Pulso',
                            style: textTheme.labelLarge?.copyWith(
                              color: pair.accent,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      bottomAction: HapticButton(
        label: _isPlaying ? 'Detener metrónomo' : 'Iniciar pulso',
        icon: _isPlaying ? Icons.stop_rounded : Icons.play_arrow_rounded,
        accentColor: pair.accent,
        haptic: HapticIntensity.medium,
        expanded: true,
        onPressed: () => _setPlaying(!_isPlaying),
      ),
    );
  }
}

class _PulseLightIndicator extends StatelessWidget {
  const _PulseLightIndicator({
    required this.isPlaying,
    required this.isAccentBeat,
    required this.beatProgress,
    required this.currentBeat,
    required this.accentColor,
    required this.trackColor,
  });

  final bool isPlaying;
  final bool isAccentBeat;
  final double beatProgress;
  final int currentBeat;
  final Color accentColor;
  final Color trackColor;

  @override
  Widget build(BuildContext context) {
    final flash = isPlaying ? (1.0 - beatProgress).clamp(0.0, 1.0) : 0.0;
    final size = 96.0 + flash * (isAccentBeat ? 36.0 : 22.0);
    return AnimatedContainer(
      duration: const Duration(milliseconds: 50),
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: isPlaying
            ? accentColor.withValues(alpha: 0.25 + flash * 0.65)
            : trackColor.withValues(alpha: 0.35),
        border: Border.all(
          color: isPlaying ? accentColor : trackColor,
          width: isAccentBeat && isPlaying ? 4 : 2,
        ),
      ),
      child: Center(
        child: Text(
          isPlaying ? '${currentBeat + 1}' : '—',
          style: Theme.of(context).textTheme.displaySmall?.copyWith(
            color: isPlaying ? Colors.white : null,
          ),
        ),
      ),
    );
  }
}

class _GraphicBarsIndicator extends StatelessWidget {
  const _GraphicBarsIndicator({
    required this.beatsPerBar,
    required this.currentBeat,
    required this.isPlaying,
    required this.accentColor,
    required this.trackColor,
    required this.borderColor,
  });

  final int beatsPerBar;
  final int currentBeat;
  final bool isPlaying;
  final Color accentColor;
  final Color trackColor;
  final Color borderColor;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(beatsPerBar, (i) {
        final active = isPlaying && i == currentBeat;
        final isFirst = i == 0;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 90),
          width: 46,
          height: active ? (isFirst ? 132 : 112) : (isFirst ? 86 : 72),
          margin: const EdgeInsets.symmetric(horizontal: 6),
          decoration: BoxDecoration(
            color: active ? accentColor : trackColor,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: active ? accentColor : borderColor),
          ),
          child: Center(
            child: Text(
              '${i + 1}',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                color: active ? Colors.white : null,
              ),
            ),
          ),
        );
      }),
    );
  }
}
