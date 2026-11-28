import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/music/music_theory.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';

/// Teclado de piano táctil con indicador de octava en cada Do y encabezado claro.
class TouchPianoKeyboard extends StatelessWidget {
  const TouchPianoKeyboard({
    super.key,
    required this.startMidi,
    required this.endMidi,
    required this.onNotePressed,
    this.highlightedMidis = const <int>{},
    this.highlightColor,
    this.height = 132,
    this.showHeader = true,
  });

  final int startMidi;
  final int endMidi;
  final ValueChanged<int> onNotePressed;
  final Set<int> highlightedMidis;
  final Color? highlightColor;
  final double height;
  final bool showHeader;

  bool _isBlack(int midi) {
    const blackPcs = {1, 3, 6, 8, 10};
    return blackPcs.contains(midi % 12);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final textTheme = Theme.of(context).textTheme;
    final activeColor = highlightColor ?? colors.melodic.accent;

    final startOctave = (startMidi ~/ 12) - 1;
    final endOctave = (endMidi ~/ 12) - 1;

    final whiteMidis = <int>[];
    for (var m = startMidi; m <= endMidi; m++) {
      if (!_isBlack(m)) whiteMidis.add(m);
    }

    const whiteWidth = 46.0;
    const blackWidth = 30.0;
    final totalWidth = whiteMidis.length * whiteWidth;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (showHeader)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.xs),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  startOctave == endOctave
                      ? 'Piano · Octava $startOctave'
                      : 'Piano · Octavas $startOctave a $endOctave',
                  style: textTheme.labelMedium?.copyWith(
                    color: colors.inkSecondary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  '${MusicTheory.midiToNoteName(startMidi)} – ${MusicTheory.midiToNoteName(endMidi)}',
                  style: textTheme.bodySmall,
                ),
              ],
            ),
          ),
        SizedBox(
          height: height,
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: SizedBox(
              width: totalWidth,
              height: height,
              child: Stack(
                children: [
                  Row(
                    children: whiteMidis.map((midi) {
                      final highlighted = highlightedMidis.contains(midi);
                      final isC = midi % 12 == 0;
                      final label = isC
                          ? MusicTheory.midiToNoteName(midi)
                          : MusicTheory.pitchClassName(midi);

                      return SizedBox(
                        width: whiteWidth,
                        height: height,
                        child: Material(
                          color: highlighted
                              ? activeColor.withValues(alpha: 0.28)
                              : colors.surface,
                          borderRadius: const BorderRadius.vertical(
                            bottom: Radius.circular(8),
                          ),
                          child: InkWell(
                            borderRadius: const BorderRadius.vertical(
                              bottom: Radius.circular(8),
                            ),
                            onTap: () {
                              HapticFeedback.lightImpact();
                              onNotePressed(midi);
                            },
                            child: Container(
                              decoration: BoxDecoration(
                                borderRadius: const BorderRadius.vertical(
                                  bottom: Radius.circular(8),
                                ),
                                border: Border.all(
                                  color: isC
                                      ? activeColor.withValues(alpha: 0.55)
                                      : colors.border,
                                  width: 0.65,
                                ),
                              ),
                              alignment: Alignment.bottomCenter,
                              padding: const EdgeInsets.only(bottom: 8),
                              child: Text(
                                label,
                                style: TextStyle(
                                  fontSize: isC ? 11.5 : 11,
                                  fontWeight: isC
                                      ? FontWeight.w700
                                      : FontWeight.w600,
                                  color: (highlighted || isC)
                                      ? activeColor
                                      : colors.inkSecondary,
                                ),
                              ),
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  ...List.generate(whiteMidis.length - 1, (idx) {
                    final leftWhite = whiteMidis[idx];
                    final blackCandidate = leftWhite + 1;
                    if (!_isBlack(blackCandidate) || blackCandidate > endMidi) {
                      return const SizedBox.shrink();
                    }
                    final highlighted = highlightedMidis.contains(
                      blackCandidate,
                    );
                    return Positioned(
                      left: (idx + 1) * whiteWidth - (blackWidth / 2),
                      top: 0,
                      width: blackWidth,
                      height: height * 0.60,
                      child: Material(
                        color: highlighted ? activeColor : colors.inkPrimary,
                        borderRadius: const BorderRadius.vertical(
                          bottom: Radius.circular(10),
                        ),
                        child: InkWell(
                          borderRadius: const BorderRadius.vertical(
                            bottom: Radius.circular(10),
                          ),
                          onTap: () {
                            HapticFeedback.lightImpact();
                            onNotePressed(blackCandidate);
                          },
                        ),
                      ),
                    );
                  }),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
