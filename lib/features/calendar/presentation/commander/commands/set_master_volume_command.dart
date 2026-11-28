import 'package:flutter_commander/flutter_commander.dart';

import '../../../../../core/audio/audio_synth_service.dart';
import '../../../domain/usecases/update_master_volume_usecase.dart';
import '../practice_effects.dart';
import '../practice_intents.dart';
import '../practice_state.dart';

class SetMasterVolumeCommand
    extends Command<SetMasterVolumeIntent, PracticeState, PracticeEffect> {
  const SetMasterVolumeCommand(this._useCase, this._audioSynth);

  final UpdateMasterVolumeUseCase _useCase;
  final AudioSynthService? _audioSynth;

  @override
  ExecutionPolicy get policy => ExecutionPolicy.restart;

  @override
  Future<void> execute(
    CommandScope<PracticeState, PracticeEffect> scope,
    SetMasterVolumeIntent intent,
  ) async {
    final next = await _useCase(scope.state.overview, intent.targetVolume);
    scope.updateState((s) => s.copyWith(overview: next));
    try {
      await _audioSynth?.setVolume(intent.targetVolume);
    } catch (_) {
      // Sin canal nativo de audio en entorno de tests o headless.
    }
  }
}
