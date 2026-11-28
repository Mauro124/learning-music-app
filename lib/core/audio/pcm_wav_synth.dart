import 'dart:math' as math;
import 'dart:typed_data';

import '../music/music_theory.dart';

enum InstrumentTimbre {
  acousticPiano('Piano acústico'),
  electricPiano('Piano eléctrico'),
  marimba('Marimba cálida'),
  acousticGuitar('Guitarra acústica'),
  softStrings('Cuerdas suaves');

  const InstrumentTimbre(this.label);
  final String label;
}

/// Evento de nota para síntesis polifónica sin jitter.
class SynthNoteEvent {
  const SynthNoteEvent({
    required this.midi,
    required this.startSec,
    required this.durationSec,
    this.velocity = 0.78,
    this.isPercussion = false,
    this.accent = false,
  });

  final int midi;
  final double startSec;
  final double durationSec;
  final double velocity;
  final bool isPercussion;
  final bool accent;
}

/// Sintetizador PCM 16-bit mono a 44.1 kHz que genera buffers WAV en memoria.
abstract final class PcmWavSynth {
  static const int sampleRate = 44100;

  static Uint8List synthesizePianoNote(
    int midi, {
    double durationSec = 0.9,
    double velocity = 0.8,
    InstrumentTimbre timbre = InstrumentTimbre.acousticPiano,
  }) {
    return synthesizeSequence([
      SynthNoteEvent(
        midi: midi,
        startSec: 0,
        durationSec: durationSec,
        velocity: velocity,
      ),
    ], timbre: timbre);
  }

  static Uint8List synthesizeWoodblock({
    required bool accent,
    bool subdivision = false,
  }) {
    final freq = accent ? 1180.0 : (subdivision ? 680.0 : 880.0);
    final duration = subdivision ? 0.045 : 0.065;
    final totalSamples = (sampleRate * duration).round();
    final buffer = Float64List(totalSamples);

    for (var i = 0; i < totalSamples; i++) {
      final t = i / sampleRate;
      final env = math.exp(-t * (subdivision ? 75.0 : 55.0));
      final attack = math.min(1.0, t / 0.002);
      final body =
          math.sin(2 * math.pi * freq * t) +
          0.35 * math.sin(2 * math.pi * (freq * 1.52) * t);
      buffer[i] = body * env * attack * (accent ? 0.72 : 0.50);
    }

    return _encodeWav(buffer);
  }

  /// Sonido suave de confirmación (arpegio breve Do6 -> Mi6 -> Sol6).
  static Uint8List synthesizeCheckChime() {
    return synthesizeSequence(const [
      SynthNoteEvent(
        midi: 84,
        startSec: 0.0,
        durationSec: 0.18,
        velocity: 0.55,
      ),
      SynthNoteEvent(
        midi: 88,
        startSec: 0.07,
        durationSec: 0.20,
        velocity: 0.60,
      ),
      SynthNoteEvent(
        midi: 91,
        startSec: 0.14,
        durationSec: 0.30,
        velocity: 0.68,
      ),
    ], timbre: InstrumentTimbre.electricPiano);
  }

  /// Mezcla polifónica de eventos en un único WAV para reproducción exacta.
  static Uint8List synthesizeSequence(
    List<SynthNoteEvent> events, {
    InstrumentTimbre timbre = InstrumentTimbre.acousticPiano,
  }) {
    if (events.isEmpty) {
      return _encodeWav(Float64List(sampleRate ~/ 10));
    }

    var maxEndSec = 0.2;
    for (final e in events) {
      final end = e.startSec + e.durationSec + 0.22;
      if (end > maxEndSec) maxEndSec = end;
    }

    final totalSamples = (sampleRate * maxEndSec).round();
    final mix = Float64List(totalSamples);

    for (final event in events) {
      final startSample = math.max(0, (event.startSec * sampleRate).round());
      if (event.isPercussion) {
        _mixWoodblockInto(
          mix,
          startSample,
          accent: event.accent,
          velocity: event.velocity,
        );
      } else {
        _mixNoteInto(
          mix,
          startSample,
          midi: event.midi,
          durationSec: event.durationSec,
          velocity: event.velocity,
          timbre: timbre,
        );
      }
    }

    // Normalización suave para evitar saturación polifónica
    var peak = 0.0;
    for (var i = 0; i < mix.length; i++) {
      final absVal = mix[i].abs();
      if (absVal > peak) peak = absVal;
    }
    if (peak > 0.90) {
      final scale = 0.88 / peak;
      for (var i = 0; i < mix.length; i++) {
        mix[i] *= scale;
      }
    }

    return _encodeWav(mix);
  }

  static void _mixNoteInto(
    Float64List mix,
    int startSample, {
    required int midi,
    required double durationSec,
    required double velocity,
    required InstrumentTimbre timbre,
  }) {
    final f0 = MusicTheory.midiToFrequency(midi);
    final tailSec = timbre == InstrumentTimbre.softStrings ? 0.24 : 0.18;
    final len = ((durationSec + tailSec) * sampleRate).round();
    final endSample = math.min(mix.length, startSample + len);

    // Graves decaen más lento que agudos en piano y guitarra
    final pitchDecayFactor = (midi - 48).clamp(0, 36) / 36.0;

    for (var i = startSample; i < endSample; i++) {
      final t = (i - startSample) / sampleRate;
      final release = t > durationSec
          ? math.max(0.0, 1.0 - (t - durationSec) / tailSec)
          : 1.0;

      final double sampleVal;
      switch (timbre) {
        case InstrumentTimbre.acousticPiano:
          final attack = math.min(1.0, t / 0.005);
          final decayRate = 1.6 + pitchDecayFactor * 1.6;
          final env = attack * math.exp(-t * decayRate);
          // Transiente breve de martillo + 6 armónicos con leve inarmonicidad
          final hammer = t < 0.014 ? math.exp(-t * 280.0) * 0.18 : 0.0;
          final wave =
              0.58 * math.sin(2 * math.pi * f0 * t) +
              0.24 *
                  math.sin(2 * math.pi * f0 * 2.001 * t) *
                  math.exp(-t * 1.4) +
              0.11 *
                  math.sin(2 * math.pi * f0 * 3.003 * t) *
                  math.exp(-t * 2.2) +
              0.05 *
                  math.sin(2 * math.pi * f0 * 4.006 * t) *
                  math.exp(-t * 3.0) +
              0.02 *
                  math.sin(2 * math.pi * f0 * 5.010 * t) *
                  math.exp(-t * 4.0) +
              hammer * math.sin(2 * math.pi * f0 * 2.5 * t);
          sampleVal = wave * env;
        case InstrumentTimbre.electricPiano:
          final attack = math.min(1.0, t / 0.004);
          final env = attack * math.exp(-t * 1.9);
          final tine =
              math.exp(-t * 18.0) * 0.22 * math.sin(2 * math.pi * f0 * 7.0 * t);
          final wave =
              0.72 * math.sin(2 * math.pi * f0 * t) +
              0.18 * math.sin(2 * math.pi * f0 * 2.0 * t) +
              0.08 * math.sin(2 * math.pi * f0 * 3.0 * t) +
              tine;
          sampleVal = wave * env;
        case InstrumentTimbre.marimba:
          final attack = math.min(1.0, t / 0.003);
          final env = attack * math.exp(-t * (4.2 + pitchDecayFactor * 2.0));
          final wave =
              0.78 * math.sin(2 * math.pi * f0 * t) +
              0.22 * math.sin(2 * math.pi * f0 * 4.0 * t) * math.exp(-t * 12.0);
          sampleVal = wave * env;
        case InstrumentTimbre.acousticGuitar:
          final attack = math.min(1.0, t / 0.006);
          final env = attack * math.exp(-t * (2.2 + pitchDecayFactor * 1.4));
          final wave =
              0.50 * math.sin(2 * math.pi * f0 * t) +
              0.26 * math.sin(2 * math.pi * f0 * 2.0 * t) * math.exp(-t * 1.2) +
              0.14 * math.sin(2 * math.pi * f0 * 3.0 * t) * math.exp(-t * 2.1) +
              0.07 * math.sin(2 * math.pi * f0 * 4.0 * t) * math.exp(-t * 3.2) +
              0.03 * math.sin(2 * math.pi * f0 * 5.0 * t) * math.exp(-t * 4.5);
          sampleVal = wave * env;
        case InstrumentTimbre.softStrings:
          final attack = math.min(1.0, t / 0.065);
          final vibrato = 1.0 + 0.0025 * math.sin(2 * math.pi * 5.2 * t);
          final freq = f0 * vibrato;
          final wave =
              0.55 * math.sin(2 * math.pi * freq * t) +
              0.25 * math.sin(2 * math.pi * freq * 2.0 * t) +
              0.12 * math.sin(2 * math.pi * freq * 3.0 * t) +
              0.08 * math.sin(2 * math.pi * freq * 4.0 * t);
          sampleVal = wave * attack * 0.85;
      }

      mix[i] += sampleVal * release * velocity * 0.48;
    }
  }

  static void _mixWoodblockInto(
    Float64List mix,
    int startSample, {
    required bool accent,
    required double velocity,
  }) {
    final freq = accent ? 1180.0 : 880.0;
    final len = (0.07 * sampleRate).round();
    final endSample = math.min(mix.length, startSample + len);

    for (var i = startSample; i < endSample; i++) {
      final t = (i - startSample) / sampleRate;
      final env = math.exp(-t * 55.0);
      final attack = math.min(1.0, t / 0.002);
      final body =
          math.sin(2 * math.pi * freq * t) +
          0.35 * math.sin(2 * math.pi * (freq * 1.52) * t);
      mix[i] += body * env * attack * velocity * (accent ? 0.65 : 0.45);
    }
  }

  static Uint8List _encodeWav(Float64List samples) {
    final dataByteLen = samples.length * 2;
    final totalLen = 44 + dataByteLen;
    final bytes = ByteData(totalLen);

    // RIFF header
    bytes.setUint8(0, 0x52);
    bytes.setUint8(1, 0x49);
    bytes.setUint8(2, 0x46);
    bytes.setUint8(3, 0x46);
    bytes.setUint32(4, 36 + dataByteLen, Endian.little);
    bytes.setUint8(8, 0x57);
    bytes.setUint8(9, 0x41);
    bytes.setUint8(10, 0x56);
    bytes.setUint8(11, 0x45);

    // fmt chunk
    bytes.setUint8(12, 0x66);
    bytes.setUint8(13, 0x6D);
    bytes.setUint8(14, 0x74);
    bytes.setUint8(15, 0x20);
    bytes.setUint32(16, 16, Endian.little);
    bytes.setUint16(20, 1, Endian.little);
    bytes.setUint16(22, 1, Endian.little);
    bytes.setUint32(24, sampleRate, Endian.little);
    bytes.setUint32(28, sampleRate * 2, Endian.little);
    bytes.setUint16(32, 2, Endian.little);
    bytes.setUint16(34, 16, Endian.little);

    // data chunk
    bytes.setUint8(36, 0x64);
    bytes.setUint8(37, 0x61);
    bytes.setUint8(38, 0x74);
    bytes.setUint8(39, 0x61);
    bytes.setUint32(40, dataByteLen, Endian.little);

    for (var i = 0; i < samples.length; i++) {
      final clamped = samples[i].clamp(-1.0, 1.0);
      bytes.setInt16(44 + i * 2, (clamped * 32767).round(), Endian.little);
    }

    return bytes.buffer.asUint8List();
  }
}
