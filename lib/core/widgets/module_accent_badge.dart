import 'package:flutter/material.dart';

import '../domain/music_module.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';

extension MusicModuleIconX on MusicModule {
  IconData get icon => switch (this) {
    MusicModule.metronome => Icons.av_timer_rounded,
    MusicModule.rhythm => Icons.graphic_eq_rounded,
    MusicModule.melodic => Icons.music_note_rounded,
    MusicModule.intonation => Icons.mic_rounded,
    MusicModule.scales => Icons.stairs_rounded,
    MusicModule.intervals => Icons.height_rounded,
    MusicModule.chords => Icons.piano_rounded,
    MusicModule.challenges => Icons.send_rounded,
  };
}

class ModuleAccentBadge extends StatelessWidget {
  const ModuleAccentBadge({
    super.key,
    required this.module,
    this.size = 44,
    this.iconSize = 22,
  });

  final MusicModule module;
  final double size;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    final pair = context.appColors.forModule(module);

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: pair.surface,
        borderRadius: BorderRadius.circular(AppSpacing.md),
      ),
      child: Icon(module.icon, color: pair.accent, size: iconSize),
    );
  }
}
