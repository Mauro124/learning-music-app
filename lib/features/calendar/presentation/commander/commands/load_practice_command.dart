import 'package:flutter_commander/flutter_commander.dart';

import '../../../../../core/audio/audio_synth_service.dart';
import '../../../domain/usecases/load_practice_overview_usecase.dart';
import '../practice_effects.dart';
import '../practice_intents.dart';
import '../practice_state.dart';

class LoadPracticeCommand
    extends Command<LoadPracticeIntent, PracticeState, PracticeEffect> {
  const LoadPracticeCommand(this._useCase, this._audioSynth);

  final LoadPracticeOverviewUseCase _useCase;
  final AudioSynthService? _audioSynth;

  @override
  ExecutionPolicy get policy => ExecutionPolicy.drop;

  @override
  Future<void> execute(
    CommandScope<PracticeState, PracticeEffect> scope,
    LoadPracticeIntent intent,
  ) async {
    final loaded = await _useCase(scope.state.overview);
    _audioSynth?.setTimbre(loaded.instrumentTimbre);
    scope.updateState(
      (s) => s.copyWith(overview: loaded, hasLoadedPrefs: true),
    );
    try {
      await _audioSynth?.setVolume(loaded.masterVolume);
    } catch (_) {
      // Sin canal nativo de audio en entorno de tests o headless.
    }
  }
}
