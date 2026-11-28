import 'package:flutter/material.dart';
import 'package:flutter_commander/flutter_commander.dart';

import '../../features/calendar/presentation/commander/practice_commander.dart';
import '../di/app_services.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_typography.dart';

/// Control reutilizable de volumen general de la aplicación.
class MasterVolumeSlider extends StatelessWidget {
  const MasterVolumeSlider({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final textTheme = Theme.of(context).textTheme;
    final volume = context.select<PracticeCommander, double>(
      (c) => c.state.masterVolume,
    );
    final percent = (volume * 100).round();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(
              volume <= 0.01
                  ? Icons.volume_off_rounded
                  : Icons.volume_up_rounded,
              size: 20,
              color: colors.melodic.accent,
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Text('Volumen general', style: textTheme.titleMedium),
            ),
            Text(
              '$percent%',
              style: AppTypography.tabular(
                textTheme.labelLarge ?? const TextStyle(),
              ),
            ),
            const SizedBox(width: AppSpacing.xs),
            IconButton(
              tooltip: 'Probar volumen',
              visualDensity: VisualDensity.compact,
              onPressed: () {
                context.services.audioSynth.playPianoNote(
                  69,
                  durationSec: 0.45,
                );
              },
              icon: const Icon(Icons.music_note_rounded, size: 18),
            ),
          ],
        ),
        Slider(
          value: volume,
          min: 0.0,
          max: 1.0,
          activeColor: colors.melodic.accent,
          onChanged: (val) {
            context.dispatch<PracticeCommander>(SetMasterVolumeIntent(val));
          },
        ),
      ],
    );
  }
}
