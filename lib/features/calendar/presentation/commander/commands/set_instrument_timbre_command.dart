import 'package:flutter_commander/flutter_commander.dart';

import '../../../../../core/audio/audio_synth_service.dart';
import '../../../domain/usecases/update_instrument_timbre_usecase.dart';
import '../practice_effects.dart';
import '../practice_intents.dart';
import '../practice_state.dart';

class SetInstrumentTimbreCommand
    extends Command<SetInstrumentTimbreIntent, PracticeState, PracticeEffect> {
  const SetInstrumentTimbreCommand(this._useCase, this._audioSynth);

  final UpdateInstrumentTimbreUseCase _useCase;
  final AudioSynthService? _audioSynth;

  @override
  ExecutionPolicy get policy => ExecutionPolicy.restart;

  @override
  Future<void> execute(
    CommandScope<PracticeState, PracticeEffect> scope,
    SetInstrumentTimbreIntent intent,
  ) async {
    _audioSynth?.setTimbre(intent.timbre);
    final next = await _useCase(scope.state.overview, intent.timbre);
    scope.updateState((s) => s.copyWith(overview: next));
  }
}
