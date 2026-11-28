import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

import 'pcm_wav_synth.dart';

class _SynthSequenceRequest {
  const _SynthSequenceRequest(this.events, this.timbre);

  final List<SynthNoteEvent> events;
  final InstrumentTimbre timbre;
}

class _SynthNoteRequest {
  const _SynthNoteRequest(this.midi, this.durationSec, this.timbre);

  final int midi;
  final double durationSec;
  final InstrumentTimbre timbre;
}

Uint8List _synthesizeSequenceIsolate(_SynthSequenceRequest req) {
  return PcmWavSynth.synthesizeSequence(req.events, timbre: req.timbre);
}

Uint8List _synthesizeNoteIsolate(_SynthNoteRequest req) {
  return PcmWavSynth.synthesizePianoNote(
    req.midi,
    durationSec: req.durationSec,
    timbre: req.timbre,
  );
}

/// Servicio de síntesis y reproducción polifónica de baja latencia
/// con síntesis PCM en Isolate para no bloquear el hilo UI.
class AudioSynthService {
  AudioSynthService()
    : _pool = List<AudioPlayer>.generate(
        4,
        (_) => AudioPlayer()..setReleaseMode(ReleaseMode.stop),
      ),
      _sequencePlayer = AudioPlayer()..setReleaseMode(ReleaseMode.stop);

  final List<AudioPlayer> _pool;
  final AudioPlayer _sequencePlayer;
  final Map<int, Uint8List> _noteCache = <int, Uint8List>{};
  InstrumentTimbre _timbre = InstrumentTimbre.acousticPiano;
  double _volume = 0.85;
  Uint8List? _accentClick;
  Uint8List? _beatClick;
  Uint8List? _subClick;
  Uint8List? _checkChime;
  int _poolIndex = 0;

  void setTimbre(InstrumentTimbre timbre) {
    if (_timbre == timbre) return;
    _timbre = timbre;
    _noteCache.clear();
  }

  Future<void> setVolume(double targetVolume) async {
    _volume = targetVolume.clamp(0.0, 1.0);
    await _sequencePlayer.setVolume(_volume);
    for (final player in _pool) {
      await player.setVolume(_volume);
    }
  }

  AudioPlayer _nextPoolPlayer() {
    final player = _pool[_poolIndex];
    _poolIndex = (_poolIndex + 1) % _pool.length;
    return player;
  }

  Future<void> playPianoNote(int midi, {double durationSec = 0.85}) async {
    final cached = _noteCache[midi];
    final Uint8List wav;
    if (cached != null) {
      wav = cached;
    } else {
      final activeTimbre = _timbre;
      wav = await compute(
        _synthesizeNoteIsolate,
        _SynthNoteRequest(midi, durationSec, activeTimbre),
      );
      if (_timbre == activeTimbre) {
        _noteCache[midi] = wav;
      }
    }
    final player = _nextPoolPlayer();
    await player.stop();
    await player.play(BytesSource(wav), volume: _volume);
  }

  Future<void> playWoodblock({
    required bool accent,
    bool subdivision = false,
  }) async {
    final Uint8List wav;
    if (subdivision) {
      wav = _subClick ??= PcmWavSynth.synthesizeWoodblock(
        accent: false,
        subdivision: true,
      );
    } else if (accent) {
      wav = _accentClick ??= PcmWavSynth.synthesizeWoodblock(accent: true);
    } else {
      wav = _beatClick ??= PcmWavSynth.synthesizeWoodblock(accent: false);
    }

    final player = _nextPoolPlayer();
    await player.stop();
    await player.play(BytesSource(wav), volume: _volume);
  }

  Future<void> playSequence(List<SynthNoteEvent> events) async {
    final wav = await compute(
      _synthesizeSequenceIsolate,
      _SynthSequenceRequest(events, _timbre),
    );
    await _sequencePlayer.stop();
    await _sequencePlayer.play(BytesSource(wav), volume: _volume);
  }

  Future<void> playCheckChime() async {
    final wav = _checkChime ??= PcmWavSynth.synthesizeCheckChime();
    final player = _nextPoolPlayer();
    await player.stop();
    await player.play(BytesSource(wav), volume: _volume);
  }

  Future<void> stopAll() async {
    await _sequencePlayer.stop();
    for (final player in _pool) {
      await player.stop();
    }
  }

  Future<void> dispose() async {
    await _sequencePlayer.dispose();
    for (final player in _pool) {
      await player.dispose();
    }
  }
}
