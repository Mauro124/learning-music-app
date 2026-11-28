import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_commander/flutter_commander.dart';
import 'package:go_router/go_router.dart';
import 'package:share_plus/share_plus.dart';

import '../../../../core/ads/ad_banner_slot.dart';
import '../../../../core/audio/pcm_wav_synth.dart';
import '../../../../core/di/app_services.dart';
import '../../../../core/domain/music_module.dart';
import '../../../../core/music/music_theory.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/haptic_button.dart';
import '../../../../core/widgets/module_accent_badge.dart';
import '../../../../core/widgets/organic_bottom_sheet.dart';
import '../../../../core/widgets/organic_card.dart';
import '../../../calendar/presentation/commander/practice_commander.dart';
import '../../../melodic/presentation/widgets/grand_staff_painter.dart';
import '../../../rhythm/domain/rhythm_models.dart';
import '../../../rhythm/presentation/widgets/percussion_staff_view.dart';
import '../../../rhythm/presentation/widgets/rhythm_figure_icon.dart';
import '../../domain/challenge_models.dart';
import '../../domain/usecases/challenges_usecases.dart';
import '../commander/challenges_commander.dart';

class ChallengesScreen extends StatefulWidget {
  const ChallengesScreen({super.key});

  @override
  State<ChallengesScreen> createState() => _ChallengesScreenState();
}

class _ChallengesScreenState extends State<ChallengesScreen> {
  final TextEditingController _codeController = TextEditingController();
  final TextEditingController _titleCtrl = TextEditingController();
  final TextEditingController _msgCtrl = TextEditingController();
  final math.Random _random = math.Random();
  static const _decodeChallenge = DecodeChallengeUseCase();
  String? _importError;

  @override
  void dispose() {
    _codeController.dispose();
    _titleCtrl.dispose();
    _msgCtrl.dispose();
    super.dispose();
  }

  Future<void> _openByCodeOrLink() async {
    final raw = _codeController.text.trim();
    if (raw.isEmpty) return;

    final commander = context.commander<ChallengesCommander>();
    final existing = commander.findByCode(raw);
    if (existing != null) {
      setState(() => _importError = null);
      if (mounted) context.push('/challenge/${existing.code}');
      return;
    }

    final decoded = _decodeChallenge(raw);
    if (decoded != null) {
      await commander.dispatch(AddOrUpdateChallengeIntent(decoded));
      setState(() => _importError = null);
      if (mounted) context.push('/challenge/${decoded.code}');
      return;
    }

    setState(() {
      _importError =
          'No encontramos ese código ni un enlace válido de desafío.';
    });
  }

  void _openCreateChallengeSheet() {
    var selectedKind = ChallengeKind.rhythm;
    _titleCtrl.text = 'Mi desafío';
    _msgCtrl.text = '¡A ver quién lo resuelve más rápido!';
    final titleCtrl = _titleCtrl;
    final msgCtrl = _msgCtrl;

    // Rítmico
    var meter = MeterSignature.fourFour;
    var rhythmBars = 2;
    var rhythmVoiceCount = 1;
    var editingRhythmVoice = 0;
    final rhythmVoices = <List<RhythmToken>>[<RhythmToken>[], <RhythmToken>[]];

    // Melódico
    var musicalKey = MusicalKey.cMajor;
    var melodicVoiceCount = 1;
    var editingMelodicVoice = 0;
    var harmonicAccompaniment = false;
    final melodicVoices = List<List<int?>>.generate(
      3,
      (_) => List<int?>.filled(4, null),
    );
    melodicVoices[0][0] = 60;

    int? maxListens = 5;
    String? errorMsg;
    var isPreviewPlaying = false;
    Timer? previewTimer;
    var sheetOpen = true;
    final audioSynth = context.services.audioSynth;

    showOrganicBottomSheet<void>(
      context: context,
      title: 'Crear dictado propio',
      subtitle: 'Compón en el pentagrama y desafía a tus compañeros.',
      child: StatefulBuilder(
        builder: (context, setSheetState) {
          final colors = context.appColors;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: ChoiceChip(
                      label: const Center(child: Text('Rítmico')),
                      selected: selectedKind == ChallengeKind.rhythm,
                      onSelected: (_) => setSheetState(() {
                        selectedKind = ChallengeKind.rhythm;
                        errorMsg = null;
                      }),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: ChoiceChip(
                      label: const Center(child: Text('Melódico')),
                      selected: selectedKind == ChallengeKind.melodic,
                      onSelected: (_) => setSheetState(() {
                        selectedKind = ChallengeKind.melodic;
                        errorMsg = null;
                      }),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              TextField(
                controller: titleCtrl,
                decoration: const InputDecoration(
                  labelText: 'Título',
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              TextField(
                controller: msgCtrl,
                decoration: const InputDecoration(
                  labelText: 'Mensaje',
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              if (selectedKind == ChallengeKind.rhythm) ...[
                Wrap(
                  spacing: AppSpacing.xs,
                  children: MeterSignature.values.map((m) {
                    return ChoiceChip(
                      label: Text(m.label),
                      selected: meter == m,
                      onSelected: (_) => setSheetState(() {
                        meter = m;
                        rhythmVoices[0].clear();
                        rhythmVoices[1].clear();
                      }),
                    );
                  }).toList(),
                ),
                const SizedBox(height: AppSpacing.xs),
                Wrap(
                  spacing: AppSpacing.xs,
                  children: [2, 3, 4].map((b) {
                    return ChoiceChip(
                      label: Text('$b comp.'),
                      selected: rhythmBars == b,
                      onSelected: (_) => setSheetState(() {
                        rhythmBars = b;
                        rhythmVoices[0].clear();
                        rhythmVoices[1].clear();
                      }),
                    );
                  }).toList(),
                ),
                const SizedBox(height: AppSpacing.xs),
                Row(
                  children: [
                    ChoiceChip(
                      label: const Text('1 voz'),
                      selected: rhythmVoiceCount == 1,
                      onSelected: (_) => setSheetState(() {
                        rhythmVoiceCount = 1;
                        editingRhythmVoice = 0;
                      }),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    ChoiceChip(
                      label: const Text('2 voces'),
                      selected: rhythmVoiceCount == 2,
                      onSelected: (_) =>
                          setSheetState(() => rhythmVoiceCount = 2),
                    ),
                    const Spacer(),
                    if (rhythmVoiceCount == 2)
                      ChoiceChip(
                        label: Text('Editando V${editingRhythmVoice + 1}'),
                        selected: true,
                        onSelected: (_) => setSheetState(
                          () => editingRhythmVoice = editingRhythmVoice == 0
                              ? 1
                              : 0,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                PercussionStaffView(
                  meter: meter,
                  bars: rhythmBars,
                  voices: rhythmVoices.take(rhythmVoiceCount).toList(),
                  lineColor: colors.inkPrimary,
                  noteColor: colors.rhythmAndMetronome.accent,
                  secondVoiceColor: colors.challenges.accent,
                  onTapToken: (v, idx) => setSheetState(() {
                    rhythmVoices[v].removeAt(idx);
                    errorMsg = null;
                  }),
                ),
                const SizedBox(height: AppSpacing.sm),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    ...RhythmFigureType.values.map((fig) {
                      return Semantics(
                        button: true,
                        label: fig.label,
                        child: ActionChip(
                          label: RhythmFigureIcon(
                            type: fig,
                            color: colors.inkPrimary,
                            size: 26,
                          ),
                          onPressed: () => setSheetState(() {
                            rhythmVoices[editingRhythmVoice].add(
                              RhythmToken(type: fig),
                            );
                            errorMsg = null;
                          }),
                        ),
                      );
                    }),
                    ActionChip(
                      label: const Text('•'),
                      onPressed: () => setSheetState(() {
                        final list = rhythmVoices[editingRhythmVoice];
                        if (list.isEmpty) return;
                        final last = list.last;
                        list[list.length - 1] = RhythmToken(
                          type: last.type,
                          dotted: !last.dotted,
                        );
                      }),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                HapticButton(
                  label: isPreviewPlaying ? 'Pausar' : 'Escuchar mi dictado',
                  icon: isPreviewPlaying
                      ? Icons.pause_rounded
                      : Icons.play_arrow_rounded,
                  variant: HapticButtonVariant.tonal,
                  accentColor: colors.rhythmAndMetronome.accent,
                  onPressed: () async {
                    if (isPreviewPlaying) {
                      previewTimer?.cancel();
                      await context.services.audioSynth.stopAll();
                      if (sheetOpen) {
                        setSheetState(() => isPreviewPlaying = false);
                      }
                      return;
                    }
                    final activeVoices = rhythmVoices
                        .take(rhythmVoiceCount)
                        .toList();
                    if (activeVoices.every((v) => v.isEmpty)) {
                      setSheetState(
                        () => errorMsg =
                            'Agrega figuras para escuchar el dictado.',
                      );
                      return;
                    }
                    const quarterSec = 60.0 / 76.0;
                    final events = <SynthNoteEvent>[
                      for (var i = 0; i < 2; i++)
                        SynthNoteEvent(
                          midi: 76,
                          startSec: i * quarterSec,
                          durationSec: 0.08,
                          isPercussion: true,
                          accent: i == 0,
                        ),
                    ];
                    const offsetSec = 2 * quarterSec;
                    var maxQuarters = 0.0;
                    for (var v = 0; v < activeVoices.length; v++) {
                      var cursor = 0.0;
                      for (final token in activeVoices[v]) {
                        if (!token.type.isRest) {
                          events.add(
                            SynthNoteEvent(
                              midi: v == 0 ? 72 : 65,
                              startSec: offsetSec + cursor * quarterSec,
                              durationSec: math.max(
                                0.12,
                                token.quarters * quarterSec * 0.8,
                              ),
                              velocity: 0.85,
                            ),
                          );
                        }
                        cursor += token.quarters;
                      }
                      if (cursor > maxQuarters) maxQuarters = cursor;
                    }
                    setSheetState(() {
                      isPreviewPlaying = true;
                      errorMsg = null;
                    });
                    await context.services.audioSynth.playSequence(events);
                    previewTimer?.cancel();
                    previewTimer = Timer(
                      Duration(
                        milliseconds:
                            ((offsetSec + maxQuarters * quarterSec) * 1000)
                                .round() +
                            150,
                      ),
                      () {
                        if (sheetOpen) {
                          setSheetState(() => isPreviewPlaying = false);
                        }
                      },
                    );
                  },
                ),
              ] else ...[
                Row(
                  children: [
                    const Text('Tonalidad: '),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: DropdownButton<MusicalKey>(
                        isExpanded: true,
                        value: musicalKey,
                        items: MusicalKey.values
                            .map(
                              (k) => DropdownMenuItem(
                                value: k,
                                child: Text(k.label),
                              ),
                            )
                            .toList(),
                        onChanged: (k) {
                          if (k != null) setSheetState(() => musicalKey = k);
                        },
                      ),
                    ),
                  ],
                ),
                Wrap(
                  spacing: AppSpacing.sm,
                  children: [1, 2, 3].map((v) {
                    return ChoiceChip(
                      label: Text('$v ${v == 1 ? "voz" : "voces"}'),
                      selected: melodicVoiceCount == v,
                      onSelected: (_) => setSheetState(() {
                        melodicVoiceCount = v;
                        if (editingMelodicVoice >= v) editingMelodicVoice = 0;
                      }),
                    );
                  }).toList(),
                ),
                SwitchListTile.adaptive(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Acompañamiento armónico'),
                  value: harmonicAccompaniment,
                  onChanged: (val) =>
                      setSheetState(() => harmonicAccompaniment = val),
                ),
                if (melodicVoiceCount > 1)
                  Wrap(
                    spacing: AppSpacing.xs,
                    children: List.generate(melodicVoiceCount, (v) {
                      return ChoiceChip(
                        label: Text('Editar Voz ${v + 1}'),
                        selected: editingMelodicVoice == v,
                        onSelected: (_) =>
                            setSheetState(() => editingMelodicVoice = v),
                      );
                    }),
                  ),
                GrandStaffView(
                  voiceCount: melodicVoiceCount,
                  beats: 4,
                  voicesMidi: melodicVoices.take(melodicVoiceCount).toList(),
                  voiceColors: [
                    colors.melodic.accent,
                    colors.intervalsAndChords.accent,
                    colors.intonationAndScales.accent,
                  ],
                  staffLineColor: colors.border,
                  clefColor: colors.inkPrimary,
                  activeBeat: -1,
                  musicalKey: musicalKey,
                  onNoteTapped: (beat, midi) => setSheetState(() {
                    melodicVoices[editingMelodicVoice][beat] = midi;
                    errorMsg = null;
                  }),
                  height: melodicVoiceCount > 1 ? 176 : 118,
                ),
                const SizedBox(height: AppSpacing.sm),
                HapticButton(
                  label: isPreviewPlaying ? 'Pausar' : 'Escuchar mi dictado',
                  icon: isPreviewPlaying
                      ? Icons.pause_rounded
                      : Icons.play_arrow_rounded,
                  variant: HapticButtonVariant.tonal,
                  accentColor: colors.melodic.accent,
                  onPressed: () async {
                    if (isPreviewPlaying) {
                      previewTimer?.cancel();
                      await context.services.audioSynth.stopAll();
                      if (sheetOpen) {
                        setSheetState(() => isPreviewPlaying = false);
                      }
                      return;
                    }
                    const beatSec = 60.0 / 76.0;
                    final events = <SynthNoteEvent>[];
                    for (var v = 0; v < melodicVoiceCount; v++) {
                      for (var b = 0; b < 4; b++) {
                        final midi = melodicVoices[v][b];
                        if (midi != null) {
                          events.add(
                            SynthNoteEvent(
                              midi: midi,
                              startSec: b * beatSec,
                              durationSec: beatSec * 0.9,
                              velocity: 0.78,
                            ),
                          );
                        }
                      }
                    }
                    if (events.isEmpty) {
                      setSheetState(
                        () => errorMsg =
                            'Ubica al menos una nota en el pentagrama.',
                      );
                      return;
                    }
                    setSheetState(() {
                      isPreviewPlaying = true;
                      errorMsg = null;
                    });
                    await context.services.audioSynth.playSequence(events);
                    previewTimer?.cancel();
                    previewTimer = Timer(
                      Duration(
                        milliseconds: (4 * beatSec * 1000).round() + 150,
                      ),
                      () {
                        if (sheetOpen) {
                          setSheetState(() => isPreviewPlaying = false);
                        }
                      },
                    );
                  },
                ),
              ],
              const SizedBox(height: AppSpacing.md),
              const Text('Límite de escuchas'),
              const SizedBox(height: AppSpacing.xs),
              Wrap(
                spacing: AppSpacing.sm,
                children: [3, 5, null].map((lim) {
                  return ChoiceChip(
                    label: Text(lim == null ? 'Ilimitadas' : '$lim escuchas'),
                    selected: maxListens == lim,
                    onSelected: (_) => setSheetState(() => maxListens = lim),
                  );
                }).toList(),
              ),
              if (errorMsg != null) ...[
                const SizedBox(height: AppSpacing.sm),
                Text(
                  errorMsg!,
                  style: TextStyle(color: colors.rhythmAndMetronome.accent),
                ),
              ],
              const SizedBox(height: AppSpacing.md),
              HapticButton(
                label: 'Enviar a un compañero',
                icon: Icons.share_rounded,
                accentColor: colors.challenges.accent,
                expanded: true,
                onPressed: () async {
                  if (selectedKind == ChallengeKind.rhythm) {
                    for (var v = 0; v < rhythmVoiceCount; v++) {
                      final err = RhythmNotationEngine.validateBars(
                        rhythmVoices[v],
                        meter,
                        expectedBars: rhythmBars,
                      );
                      if (err != null) {
                        setSheetState(() => errorMsg = 'Voz ${v + 1}: $err');
                        return;
                      }
                    }
                  } else {
                    for (var v = 0; v < melodicVoiceCount; v++) {
                      if (melodicVoices[v].contains(null)) {
                        setSheetState(() {
                          errorMsg =
                              'Completa los 4 pulsos de la Voz ${v + 1} en el pentagrama.';
                        });
                        return;
                      }
                    }
                  }

                  final author =
                      context.commander<PracticeCommander>().state.userName ??
                      'Estudiante';
                  final code = PeerChallenge.generateShortCode(_random);

                  final List<List<String>> voicePayloads;
                  if (selectedKind == ChallengeKind.rhythm) {
                    voicePayloads = rhythmVoices
                        .take(rhythmVoiceCount)
                        .map((list) => list.map((t) => t.serialize()).toList())
                        .toList();
                  } else {
                    voicePayloads = melodicVoices
                        .take(melodicVoiceCount)
                        .map((list) => list.map((m) => '${m ?? 60}').toList())
                        .toList();
                  }

                  final challenge = PeerChallenge(
                    code: code,
                    title: titleCtrl.text.trim().isEmpty
                        ? 'Desafío $code'
                        : titleCtrl.text.trim(),
                    authorName: author,
                    message: msgCtrl.text.trim(),
                    kind: selectedKind,
                    meterOrKeyLabel: selectedKind == ChallengeKind.rhythm
                        ? meter.label
                        : musicalKey.label,
                    bpm: 76,
                    maxListens: maxListens,
                    voiceCount: selectedKind == ChallengeKind.rhythm
                        ? rhythmVoiceCount
                        : melodicVoiceCount,
                    bars: rhythmBars,
                    harmonicAccompaniment: harmonicAccompaniment,
                    timeLimitSeconds: null,
                    payloadIds: voicePayloads.first,
                    voicePayloads: voicePayloads,
                  );

                  await context.dispatch<ChallengesCommander>(
                    AddOrUpdateChallengeIntent(challenge),
                  );

                  if (context.mounted) Navigator.of(context).pop();

                  await Share.share(
                    'Te envié un dictado en Learning Music App (${challenge.title}).\nCódigo: ${challenge.code}\nEnlace: ${challenge.shareLink}',
                  );
                },
              ),
            ],
          );
        },
      ),
    ).whenComplete(() {
      sheetOpen = false;
      previewTimer?.cancel();
      audioSynth.stopAll();
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final textTheme = Theme.of(context).textTheme;
    final challenges = context.select<ChallengesCommander, List<PeerChallenge>>(
      (c) => c.state.challenges,
    );

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.md,
            AppSpacing.lg,
            120,
          ),
          children: [
            Text('Desafíos', style: textTheme.headlineLarge),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Compón tus propios dictados y compártelos.',
              style: textTheme.bodyMedium,
            ),
            const SizedBox(height: AppSpacing.md),
            OrganicCard(
              padding: const EdgeInsets.all(AppSpacing.md),
              backgroundColor: colors.challenges.surface,
              borderColor: colors.challenges.accent.withValues(alpha: 0.25),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      const ModuleAccentBadge(
                        module: MusicModule.challenges,
                        size: 42,
                        iconSize: 20,
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Text(
                          'Crear dictado propio',
                          style: textTheme.titleLarge,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                  HapticButton(
                    label: 'Crear y enviar dictado',
                    icon: Icons.send_rounded,
                    accentColor: colors.challenges.accent,
                    onPressed: _openCreateChallengeSheet,
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            OrganicCard(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Tengo un código o enlace',
                    style: textTheme.titleMedium,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _codeController,
                          textCapitalization: TextCapitalization.characters,
                          decoration: const InputDecoration(
                            hintText: 'Ej. SOL-482',
                            border: OutlineInputBorder(),
                            isDense: true,
                          ),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      HapticButton(
                        label: 'Abrir',
                        accentColor: colors.challenges.accent,
                        onPressed: _openByCodeOrLink,
                      ),
                    ],
                  ),
                  if (_importError != null) ...[
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      _importError!,
                      style: textTheme.bodySmall?.copyWith(
                        color: colors.rhythmAndMetronome.accent,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            const AdBannerSlot(),
            if (challenges.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.lg),
              Text('Recibidos y enviados', style: textTheme.titleLarge),
              const SizedBox(height: AppSpacing.md),
              ...challenges.map((c) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.md),
                  child: OrganicCard(
                    onTap: () {
                      HapticFeedback.lightImpact();
                      context.push('/challenge/${c.code}');
                    },
                    child: Row(
                      children: [
                        const ModuleAccentBadge(module: MusicModule.challenges),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${c.title} · ${c.code}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: textTheme.titleMedium,
                              ),
                              const SizedBox(height: 2),
                              Text(
                                c.isCompleted
                                    ? 'Completado (${c.completedAccuracy}% · ${c.completedSeconds ?? 0}s)'
                                    : 'De ${c.authorName} · ${c.meterOrKeyLabel} · ${c.voiceCount}v',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: textTheme.bodyMedium,
                              ),
                            ],
                          ),
                        ),
                        Icon(
                          c.isCompleted
                              ? Icons.check_circle_rounded
                              : Icons.arrow_forward_ios_rounded,
                          size: 18,
                          color: c.isCompleted
                              ? colors.melodic.accent
                              : colors.challenges.accent,
                        ),
                      ],
                    ),
                  ),
                );
              }),
            ],
          ],
        ),
      ),
    );
  }
}
