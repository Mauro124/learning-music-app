import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_commander/flutter_commander.dart';
import 'package:share_plus/share_plus.dart';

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
import '../../../rhythm/domain/rhythm_models.dart';
import '../../../rhythm/presentation/widgets/percussion_staff_view.dart';
import '../../../rhythm/presentation/widgets/rhythm_figure_icon.dart';
import '../../domain/challenge_models.dart';
import '../commander/challenges_commander.dart';

class ChallengeDetailScreen extends StatefulWidget {
  const ChallengeDetailScreen({super.key, required this.code});

  final String code;

  @override
  State<ChallengeDetailScreen> createState() => _ChallengeDetailScreenState();
}

class _ChallengeDetailScreenState extends State<ChallengeDetailScreen> {
  final List<RhythmToken> _rhythmAnswer = <RhythmToken>[];
  List<List<int?>> _melodicAnswer = <List<int?>>[];
  bool _initialized = false;

  int _elapsedSeconds = 0;
  Timer? _stopwatchTimer;
  Timer? _playTimer;
  bool _isPlaying = false;
  String? _validationError;

  @override
  void dispose() {
    _stopwatchTimer?.cancel();
    _playTimer?.cancel();
    super.dispose();
  }

  void _ensureInit(PeerChallenge challenge) {
    if (_initialized) return;
    _initialized = true;
    if (challenge.kind == ChallengeKind.melodic) {
      final voices = challenge.resolvedVoices;
      _melodicAnswer = List<List<int?>>.generate(
        voices.length,
        (v) => List<int?>.filled(voices[v].length, null),
      );
    }
    if (!challenge.isCompleted) {
      _stopwatchTimer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (!mounted) return;
        setState(() => _elapsedSeconds++);
      });
    }
  }

  MeterSignature _meterFromLabel(String label) {
    return MeterSignature.values.firstWhere(
      (m) => m.label == label,
      orElse: () => MeterSignature.sixEight,
    );
  }

  MusicalKey _keyFromLabel(String label) {
    return MusicalKey.values.firstWhere(
      (k) => k.label == label,
      orElse: () => MusicalKey.cMajor,
    );
  }

  Future<void> _stopPlayback() async {
    _playTimer?.cancel();
    await context.services.audioSynth.stopAll();
    if (mounted) setState(() => _isPlaying = false);
  }

  Future<void> _playChallenge(PeerChallenge challenge) async {
    if (challenge.maxListens != null &&
        challenge.listensUsed >= challenge.maxListens!) {
      return;
    }
    final audioSynth = context.services.audioSynth;
    await context.dispatch<ChallengesCommander>(
      IncrementChallengeListenIntent(challenge.code),
    );

    final beatSec = 60.0 / challenge.bpm;
    final events = <SynthNoteEvent>[];
    final voices = challenge.resolvedVoices;

    if (challenge.kind == ChallengeKind.rhythm) {
      for (var v = 0; v < voices.length; v++) {
        var cursor = 0.0;
        for (final id in voices[v]) {
          final token = RhythmToken.deserialize(id);
          if (token != null) {
            if (!token.type.isRest) {
              events.add(
                SynthNoteEvent(
                  midi: v == 0 ? 72 : 60,
                  startSec: cursor * beatSec,
                  durationSec: math.max(0.12, token.quarters * beatSec * 0.8),
                ),
              );
            }
            cursor += token.quarters;
          }
        }
      }
    } else {
      for (var v = 0; v < voices.length; v++) {
        for (var i = 0; i < voices[v].length; i++) {
          final midi = int.tryParse(voices[v][i]) ?? 60;
          events.add(
            SynthNoteEvent(
              midi: midi,
              startSec: i * beatSec,
              durationSec: beatSec * 0.9,
            ),
          );
        }
      }
      if (challenge.harmonicAccompaniment) {
        final key = _keyFromLabel(challenge.meterOrKeyLabel);
        final root = 48 + key.tonicPc;
        events.add(
          SynthNoteEvent(midi: root, startSec: 0, durationSec: beatSec * 2),
        );
        events.add(
          SynthNoteEvent(
            midi: root + (key.isMinor ? 3 : 4),
            startSec: 0,
            durationSec: beatSec * 2,
            velocity: 0.45,
          ),
        );
      }
    }

    setState(() => _isPlaying = true);
    await audioSynth.playSequence(events);
    var maxEndSec = 0.8;
    for (final e in events) {
      final end = e.startSec + e.durationSec;
      if (end > maxEndSec) maxEndSec = end;
    }
    _playTimer?.cancel();
    _playTimer = Timer(
      Duration(milliseconds: (maxEndSec * 1000).round() + 150),
      () {
        if (mounted) setState(() => _isPlaying = false);
      },
    );
  }

  Future<void> _submit(PeerChallenge challenge) async {
    HapticFeedback.mediumImpact();
    final int accuracy;

    if (challenge.kind == ChallengeKind.rhythm) {
      final meter = _meterFromLabel(challenge.meterOrKeyLabel);
      final err = RhythmNotationEngine.validateBars(
        _rhythmAnswer,
        meter,
        expectedBars: challenge.bars,
      );
      if (err != null) {
        setState(() => _validationError = err);
        return;
      }
      final targetTokens = challenge.resolvedVoices.first
          .map(RhythmToken.deserialize)
          .whereType<RhythmToken>()
          .toList();
      accuracy = RhythmNotationEngine.compareAccuracy(
        targetTokens,
        _rhythmAnswer,
      );
    } else {
      final voices = challenge.resolvedVoices;
      var total = 0;
      var correct = 0;
      for (var v = 0; v < voices.length; v++) {
        for (var b = 0; b < voices[v].length; b++) {
          total++;
          if (_melodicAnswer[v][b]?.toString() == voices[v][b]) {
            correct++;
          }
        }
      }
      accuracy = total == 0 ? 0 : ((correct / total) * 100).round();
    }

    _stopwatchTimer?.cancel();
    await context.dispatch<ChallengesCommander>(
      MarkChallengeCompletedIntent(
        code: challenge.code,
        accuracy: accuracy,
        completedSeconds: _elapsedSeconds,
      ),
    );

    if (!mounted) return;
    await context.dispatch<PracticeCommander>(
      LogSessionIntent(
        module: MusicModule.challenges,
        minutes: math.max(1, (_elapsedSeconds / 60).ceil()),
        accuracyPercent: accuracy,
      ),
    );
  }

  String _formatDuration(int totalSeconds) {
    final m = (totalSeconds ~/ 60).toString().padLeft(2, '0');
    final s = (totalSeconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final textTheme = Theme.of(context).textTheme;
    final challenge = context.select<ChallengesCommander, PeerChallenge?>(
      (c) => c.findByCode(widget.code),
    );
    if (challenge == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Desafío')),
        body: const Center(child: Text('Desafío no encontrado.')),
      );
    }

    _ensureInit(challenge);

    final listensLeft = challenge.maxListens == null
        ? 'Ilimitadas'
        : '${(challenge.maxListens! - challenge.listensUsed).clamp(0, challenge.maxListens!)} / ${challenge.maxListens}';
    final canListen =
        challenge.maxListens == null ||
        challenge.listensUsed < challenge.maxListens!;

    final timeExceeded =
        challenge.timeLimitSeconds != null &&
        _elapsedSeconds > challenge.timeLimitSeconds!;

    return PracticeScaffold(
      module: MusicModule.challenges,
      body: ListView(
        children: [
          OrganicCard(
            backgroundColor: colors.challenges.surface,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Flexible(
                      child: Text(
                        '${challenge.title} (${challenge.code})',
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.titleLarge,
                      ),
                    ),
                    Text(
                      _formatDuration(
                        challenge.isCompleted
                            ? (challenge.completedSeconds ?? _elapsedSeconds)
                            : _elapsedSeconds,
                      ),
                      style:
                          AppTypography.tabular(
                            textTheme.titleMedium ?? const TextStyle(),
                          ).copyWith(
                            color: timeExceeded
                                ? colors.rhythmAndMetronome.accent
                                : colors.challenges.accent,
                          ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  'De ${challenge.authorName}: "${challenge.message}"',
                  style: textTheme.bodyMedium,
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  'Escuchas: $listensLeft${challenge.timeLimitSeconds != null ? " · Meta: ${challenge.timeLimitSeconds}s" : ""}',
                  style: textTheme.bodySmall,
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          if (challenge.isCompleted) ...[
            OrganicCard(
              backgroundColor: colors.melodic.surface,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Resumen Comparativo', style: textTheme.titleLarge),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    'Precisión: ${challenge.completedAccuracy}%\nTiempo: ${_formatDuration(challenge.completedSeconds ?? 0)}\nEscuchas usadas: ${challenge.listensUsed}',
                    style: textTheme.titleMedium,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  HapticButton(
                    label: 'Devolver desafío',
                    icon: Icons.reply_rounded,
                    accentColor: colors.challenges.accent,
                    onPressed: () {
                      Share.share(
                        '¡Resolví tu desafío ${challenge.code} con ${challenge.completedAccuracy}% en ${_formatDuration(challenge.completedSeconds ?? 0)}! ¿Podés superarlo?',
                      );
                    },
                  ),
                ],
              ),
            ),
          ] else if (challenge.kind == ChallengeKind.rhythm) ...[
            OrganicCard(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: PercussionStaffView(
                meter: _meterFromLabel(challenge.meterOrKeyLabel),
                bars: challenge.bars,
                voices: [_rhythmAnswer],
                lineColor: colors.inkPrimary,
                noteColor: colors.challenges.accent,
                onTapToken: (_, idx) => setState(() {
                  _rhythmAnswer.removeAt(idx);
                  _validationError = null;
                }),
              ),
            ),
            if (_validationError != null) ...[
              const SizedBox(height: AppSpacing.xs),
              Text(
                _validationError!,
                style: TextStyle(color: colors.rhythmAndMetronome.accent),
              ),
            ],
            const SizedBox(height: AppSpacing.md),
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
                      borderRadius: 14,
                      onTap: () => setState(() {
                        _rhythmAnswer.add(RhythmToken(type: fig));
                        _validationError = null;
                      }),
                      child: RhythmFigureIcon(
                        type: fig,
                        color: colors.inkPrimary,
                        size: 30,
                      ),
                    ),
                  );
                }),
                OrganicCard(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  borderRadius: 14,
                  backgroundColor: colors.challenges.surface,
                  onTap: _rhythmAnswer.isEmpty
                      ? null
                      : () => setState(() {
                          final last = _rhythmAnswer.last;
                          _rhythmAnswer[_rhythmAnswer.length - 1] = RhythmToken(
                            type: last.type,
                            dotted: !last.dotted,
                          );
                        }),
                  child: SizedBox(
                    height: 30,
                    child: Center(
                      child: Text(
                        '•',
                        style: textTheme.headlineMedium?.copyWith(
                          color: colors.challenges.accent,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ] else ...[
            OrganicCard(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: GrandStaffView(
                voiceCount: _melodicAnswer.length,
                beats: _melodicAnswer.first.length,
                voicesMidi: _melodicAnswer,
                voiceColors: [
                  colors.challenges.accent,
                  colors.melodic.accent,
                  colors.intervalsAndChords.accent,
                ],
                staffLineColor: colors.border,
                clefColor: colors.inkPrimary,
                activeBeat: -1,
                musicalKey: _keyFromLabel(challenge.meterOrKeyLabel),
                onNoteTapped: (beat, midi) => setState(() {
                  _melodicAnswer[0][beat] = midi;
                }),
                height: _melodicAnswer.length > 1 ? 180 : 128,
              ),
            ),
          ],
        ],
      ),
      bottomAction: challenge.isCompleted
          ? null
          : Row(
              children: [
                Expanded(
                  child: HapticButton(
                    label: _isPlaying
                        ? 'Pausar'
                        : (canListen ? 'Escuchar' : 'Sin escuchas'),
                    icon: _isPlaying
                        ? Icons.pause_rounded
                        : Icons.play_arrow_rounded,
                    accentColor: colors.challenges.accent,
                    onPressed: _isPlaying
                        ? _stopPlayback
                        : (canListen ? () => _playChallenge(challenge) : null),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: HapticButton(
                    label: 'Enviar respuesta',
                    icon: Icons.check_rounded,
                    accentColor: colors.melodic.accent,
                    onPressed: () => _submit(challenge),
                  ),
                ),
              ],
            ),
    );
  }
}
