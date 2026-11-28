import 'package:flutter_commander/flutter_commander.dart';

import '../../../../core/audio/pcm_wav_synth.dart';
import '../../../../core/domain/music_module.dart';
import '../../domain/entities/practice_entities.dart';

class LoadPracticeIntent extends CommandIntent {
  const LoadPracticeIntent();
}

class SetUserNameIntent extends CommandIntent {
  const SetUserNameIntent(this.name);

  final String name;
}

class LogSessionIntent extends CommandIntent {
  const LogSessionIntent({
    required this.module,
    required this.minutes,
    required this.accuracyPercent,
  });

  final MusicModule module;
  final int minutes;
  final int accuracyPercent;
}

class AddStudyGoalIntent extends CommandIntent {
  const AddStudyGoalIntent({
    required this.title,
    required this.date,
    this.reminderTime,
    this.reminderDateTime,
  });

  final String title;
  final DateTime date;
  final String? reminderTime;
  final DateTime? reminderDateTime;
}

class ToggleStudyGoalIntent extends CommandIntent {
  const ToggleStudyGoalIntent({
    required this.goalId,
    required this.targetCompleted,
  });

  final String goalId;
  final bool targetCompleted;
}

class DeleteStudyGoalIntent extends CommandIntent {
  const DeleteStudyGoalIntent(this.goal);

  final StudyGoalItem goal;
}

class SetInstrumentTimbreIntent extends CommandIntent {
  const SetInstrumentTimbreIntent(this.timbre);

  final InstrumentTimbre timbre;
}

class SetMasterVolumeIntent extends CommandIntent {
  const SetMasterVolumeIntent(this.targetVolume);

  final double targetVolume;
}
