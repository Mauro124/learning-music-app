import 'package:flutter_commander/flutter_commander.dart';

import '../../../../core/audio/audio_synth_service.dart';
import '../../domain/repositories/practice_repository.dart';
import '../../domain/usecases/practice_usecases.dart';
import 'commands/add_study_goal_command.dart';
import 'commands/delete_study_goal_command.dart';
import 'commands/load_practice_command.dart';
import 'commands/log_session_command.dart';
import 'commands/set_instrument_timbre_command.dart';
import 'commands/set_master_volume_command.dart';
import 'commands/set_user_name_command.dart';
import 'commands/toggle_study_goal_command.dart';
import 'practice_effects.dart';
import 'practice_state.dart';

export 'commands/add_study_goal_command.dart';
export 'commands/delete_study_goal_command.dart';
export 'commands/load_practice_command.dart';
export 'commands/log_session_command.dart';
export 'commands/set_instrument_timbre_command.dart';
export 'commands/set_master_volume_command.dart';
export 'commands/set_user_name_command.dart';
export 'commands/toggle_study_goal_command.dart';
export 'practice_effects.dart';
export 'practice_intents.dart';
export 'practice_state.dart';

/// Orquestador MVI con comandos atómicos para progreso, agenda y audio.
class PracticeCommander extends Commander<PracticeState, PracticeEffect> {
  PracticeCommander({
    required PracticeRepository repository,
    AudioSynthService? audioSynth,
  }) : super(PracticeState.initial()) {
    bind(
      LoadPracticeCommand(LoadPracticeOverviewUseCase(repository), audioSynth),
    );
    bind(SetUserNameCommand(SaveUserNameUseCase(repository)));
    bind(LogSessionCommand(LogPracticeSessionUseCase(repository)));
    bind(AddStudyGoalCommand(AddStudyGoalUseCase(repository)));
    bind(ToggleStudyGoalCommand(ToggleStudyGoalUseCase(repository)));
    bind(DeleteStudyGoalCommand(DeleteStudyGoalUseCase(repository)));
    bind(
      SetInstrumentTimbreCommand(
        UpdateInstrumentTimbreUseCase(repository),
        audioSynth,
      ),
    );
    bind(
      SetMasterVolumeCommand(UpdateMasterVolumeUseCase(repository), audioSynth),
    );
  }
}
