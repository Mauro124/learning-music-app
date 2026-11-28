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
import '../../../../core/widgets/haptic_button.dart';
import '../../../../core/widgets/organic_card.dart';
import '../../../../core/widgets/practice_scaffold.dart';
import '../../../calendar/presentation/commander/practice_commander.dart';
import '../../../melodic/presentation/widgets/grand_staff_painter.dart';
import '../../domain/usecases/chords_usecases.dart';
import '../widgets/circle_of_fifths_picker.dart';

enum ChordsPracticeMode { earIdentify, staffAnalyze }

class ChordsScreen extends StatefulWidget {
  const ChordsScreen({super.key});

  @override
  State<ChordsScreen> createState() => _ChordsScreenState();
}

class _ChordsScreenState extends State<ChordsScreen> {
  final math.Random _random = math.Random();
  static const _generateProgression = GenerateChordProgressionUseCase();
  static const _evaluateProgression = EvaluateChordProgressionUseCase();

  MusicalKey _key = MusicalKey.cMajor;
  int _chordCount = 4;
  ChordsPracticeMode _mode = ChordsPracticeMode.earIdentify;

  final Set<String> _majorDegrees = <String>{'I', 'ii', 'IV', 'V', 'V7', 'vi'};
  final Set<String> _minorDegrees = <String>{'i', 'ii°', 'iv', 'V', 'V7', 'VI'};

  late List<VoicedChord> _progression;
  late List<String?> _answers;
  int _selectedSlot = 0;
  bool _verified = false;
  bool _isPlaying = false;
  Timer? _playTimer;

  Set<String> get _currentAllowedDegrees =>
      _key.isMinor ? _minorDegrees : _majorDegrees;

  List<String> get _allDegreesForMode => _key.isMinor
      ? const ['i', 'ii°', 'III', 'iv', 'V', 'V7', 'VI', 'vii°']
      : const ['I', 'ii', 'iii', 'IV', 'V', 'V7', 'vi', 'vii°'];

  String _displayRoman(String raw) => raw.toUpperCase();

  @override
  void initState() {
    super.initState();
    _nextProgression();
  }

  void _nextProgression() {
    _progression = _generateProgression(
      key: _key,
      random: _random,
      chordCount: _chordCount,
      allowedRomans: _currentAllowedDegrees,
    );
    _answers = List<String?>.filled(_progression.length, null);
    _selectedSlot = 0;
    _verified = false;
  }

  Future<void> _playSingleChord(int index) async {
    HapticFeedback.lightImpact();
    setState(() => _selectedSlot = index);
    if (_mode == ChordsPracticeMode.staffAnalyze) return;

    final chord = _progression[index];
    await context.services.audioSynth.playSequence(
      chord.voicesMidi
          .map(
            (m) => SynthNoteEvent(
              midi: m,
              startSec: 0.0,
              durationSec: 1.0,
              velocity: 0.72,
            ),
          )
          .toList(),
    );
  }

  @override
  void dispose() {
    _playTimer?.cancel();
    super.dispose();
  }

  Future<void> _stopPlayback() async {
    _playTimer?.cancel();
    await context.services.audioSynth.stopAll();
    if (mounted) setState(() => _isPlaying = false);
  }

  Future<void> _playFullProgression() async {
    final events = <SynthNoteEvent>[];
    for (var i = 0; i < _progression.length; i++) {
      final start = i * 1.1;
      for (final m in _progression[i].voicesMidi) {
        events.add(
          SynthNoteEvent(
            midi: m,
            startSec: start,
            durationSec: 1.02,
            velocity: 0.70,
          ),
        );
      }
    }
    setState(() => _isPlaying = true);
    await context.services.audioSynth.playSequence(events);
    _playTimer?.cancel();
    _playTimer = Timer(
      Duration(milliseconds: _progression.length * 1100 + 200),
      () {
        if (mounted) setState(() => _isPlaying = false);
      },
    );
  }

  void _pickRoman(String roman) {
    HapticFeedback.lightImpact();
    setState(() {
      _answers[_selectedSlot] = roman;
      _verified = false;
      final nextEmpty = _answers.indexWhere((a) => a == null);
      if (nextEmpty != -1) {
        _selectedSlot = nextEmpty;
      }
    });
  }

  void _verify() {
    HapticFeedback.mediumImpact();
    final accuracy = _evaluateProgression(
      target: _progression,
      answers: _answers,
    );
    if (accuracy == 100) {
      context.services.audioSynth.playCheckChime();
    }
    context.dispatch<PracticeCommander>(
      LogSessionIntent(
        module: MusicModule.chords,
        minutes: 5,
        accuracyPercent: accuracy,
      ),
    );
    setState(() => _verified = true);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final textTheme = Theme.of(context).textTheme;
    final pair = colors.forModule(MusicModule.chords);

    final romanChoices = _allDegreesForMode
        .where(_currentAllowedDegrees.contains)
        .toList();

    final isComplete = !_answers.contains(null);
    final showStaffNotes =
        _mode == ChordsPracticeMode.staffAnalyze || _verified;

    final staffVoices = List<List<int?>>.generate(4, (vIdx) {
      return List<int?>.generate(_progression.length, (cIdx) {
        if (!showStaffNotes) return null;
        return _progression[cIdx].voicesMidi[3 - vIdx];
      });
    });

    return PracticeScaffold(
      module: MusicModule.chords,
      settingsTitle: 'Ajustes de Enlaces',
      settingsSubtitle: 'Grados, tonalidad y cantidad de acordes.',
      settingsBuilder: (sheetContext) => StatefulBuilder(
        builder: (context, setSheetState) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Grados incluidos en el enlace',
                style: textTheme.titleMedium,
              ),
              const SizedBox(height: AppSpacing.sm),
              Wrap(
                spacing: AppSpacing.xs,
                runSpacing: AppSpacing.xs,
                children: _allDegreesForMode.map((deg) {
                  final selected = _currentAllowedDegrees.contains(deg);
                  return FilterChip(
                    label: Text(_displayRoman(deg)),
                    selected: selected,
                    onSelected: (val) {
                      setState(() {
                        if (val) {
                          _currentAllowedDegrees.add(deg);
                        } else if (_currentAllowedDegrees.length > 2) {
                          _currentAllowedDegrees.remove(deg);
                        }
                        _nextProgression();
                      });
                      setSheetState(() {});
                    },
                  );
                }).toList(),
              ),
              const SizedBox(height: AppSpacing.lg),
              Text('Cantidad de acordes', style: textTheme.titleMedium),
              const SizedBox(height: AppSpacing.sm),
              Wrap(
                spacing: AppSpacing.sm,
                children: [4, 6, 8].map((count) {
                  return ChoiceChip(
                    label: Text('$count acordes'),
                    selected: _chordCount == count,
                    onSelected: (_) {
                      setState(() {
                        _chordCount = count;
                        _nextProgression();
                      });
                      setSheetState(() {});
                    },
                  );
                }).toList(),
              ),
              const SizedBox(height: AppSpacing.lg),
              Text(
                'Círculo de quintas y relativas',
                style: textTheme.titleMedium,
              ),
              const SizedBox(height: AppSpacing.sm),
              Center(
                child: CircleOfFifthsPicker(
                  selectedKey: _key,
                  accentColor: pair.accent,
                  onKeySelected: (k) {
                    setState(() {
                      _key = k;
                      _nextProgression();
                    });
                    setSheetState(() {});
                  },
                ),
              ),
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
                  selected: _mode == ChordsPracticeMode.earIdentify,
                  onSelected: (_) => setState(() {
                    _mode = ChordsPracticeMode.earIdentify;
                    _nextProgression();
                  }),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: ChoiceChip(
                  label: const Center(child: Text('Cifrar (Pentagrama)')),
                  selected: _mode == ChordsPracticeMode.staffAnalyze,
                  onSelected: (_) => setState(() {
                    _mode = ChordsPracticeMode.staffAnalyze;
                    _nextProgression();
                  }),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          OrganicCard(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${_key.label} · $_chordCount acordes a 4 voces',
                  style: textTheme.titleMedium,
                ),
                const SizedBox(height: AppSpacing.xs),
                GrandStaffView(
                  voiceCount: 4,
                  beats: _progression.length,
                  voicesMidi: staffVoices,
                  voiceColors: [
                    pair.accent,
                    colors.melodic.accent,
                    colors.intonationAndScales.accent,
                    colors.rhythmAndMetronome.accent,
                  ],
                  staffLineColor: colors.border,
                  clefColor: colors.inkPrimary,
                  activeBeat: _selectedSlot,
                  musicalKey: _key,
                  height: 176,
                ),
                const SizedBox(height: AppSpacing.sm),
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.sm,
                  children: List.generate(_progression.length, (i) {
                    final selected = _selectedSlot == i;
                    final answer = _answers[i];
                    Color bg = colors.surfaceMuted;
                    Color border = selected ? pair.accent : colors.border;

                    if (_verified) {
                      final ok = answer == _progression[i].romanNumeral;
                      bg = ok
                          ? colors.melodic.surface
                          : colors.rhythmAndMetronome.surface;
                      border = ok
                          ? colors.melodic.accent
                          : colors.rhythmAndMetronome.accent;
                    }

                    return InkWell(
                      borderRadius: BorderRadius.circular(16),
                      onTap: () => _playSingleChord(i),
                      child: Container(
                        width: 66,
                        height: 64,
                        decoration: BoxDecoration(
                          color: bg,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: border,
                            width: selected ? 2 : 1,
                          ),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              answer != null ? _displayRoman(answer) : '?',
                              style: textTheme.titleLarge,
                            ),
                            if (_verified)
                              Text(
                                '(${_displayRoman(_progression[i].romanNumeral)})',
                                style: textTheme.bodySmall,
                              ),
                          ],
                        ),
                      ),
                    );
                  }),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Text('Cifrado romano', style: textTheme.titleMedium),
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: romanChoices.map((r) {
              return HapticButton(
                label: _displayRoman(r),
                variant: HapticButtonVariant.tonal,
                onPressed: () => _pickRoman(r),
              );
            }).toList(),
          ),
          const SizedBox(height: AppSpacing.md),
          HapticButton(
            label: 'Nueva progresión',
            icon: Icons.refresh_rounded,
            variant: HapticButtonVariant.ghost,
            onPressed: () => setState(_nextProgression),
          ),
        ],
      ),
      bottomAction: Row(
        children: [
          if (_mode == ChordsPracticeMode.earIdentify) ...[
            Expanded(
              child: HapticButton(
                label: _isPlaying ? 'Pausar' : 'Escuchar enlace',
                icon: _isPlaying
                    ? Icons.pause_rounded
                    : Icons.play_arrow_rounded,
                accentColor: pair.accent,
                onPressed: _isPlaying ? _stopPlayback : _playFullProgression,
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
          ],
          Expanded(
            child: HapticButton(
              label: 'Verificar',
              icon: Icons.check_rounded,
              accentColor: colors.melodic.accent,
              haptic: HapticIntensity.medium,
              onPressed: isComplete ? _verify : null,
            ),
          ),
        ],
      ),
    );
  }
}
