import 'dart:math' as math;
import 'dart:typed_data';

import '../music/music_theory.dart';

class PitchReading {
  const PitchReading({
    required this.frequencyHz,
    required this.midiNote,
    required this.noteName,
    required this.centsOffset,
    required this.rms,
    required this.isVoiced,
  });

  static const PitchReading silent = PitchReading(
    frequencyHz: 0,
    midiNote: 0,
    noteName: '—',
    centsOffset: 0,
    rms: 0,
    isVoiced: false,
  );

  final double frequencyHz;
  final int midiNote;
  final String noteName;
  final double centsOffset;
  final double rms;
  final bool isVoiced;
}

/// Implementación pura en Dart del algoritmo YIN para detección de $f_0$.
abstract final class YinPitchDetector {
  static PitchReading detect(
    Float64List samples, {
    int sampleRate = 44100,
    double threshold = 0.15,
    double minFrequency = 75.0,
    double maxFrequency = 1100.0,
    double minRms = 0.012,
  }) {
    if (samples.length < 256) return PitchReading.silent;

    var sumSq = 0.0;
    for (var i = 0; i < samples.length; i++) {
      final s = samples[i];
      sumSq += s * s;
    }
    final rms = math.sqrt(sumSq / samples.length);
    if (rms < minRms) return PitchReading.silent;

    final halfLen = samples.length ~/ 2;
    final minTau = math.max(2, (sampleRate / maxFrequency).floor());
    final maxTau = math.min(halfLen - 1, (sampleRate / minFrequency).ceil());
    if (maxTau <= minTau) return PitchReading.silent;

    // 1. Función diferencia d(tau) + 2. Normalización acumulada (CMND)
    final cmnd = Float64List(maxTau + 1);
    cmnd[0] = 1.0;
    var runningSum = 0.0;

    for (var tau = 1; tau <= maxTau; tau++) {
      var diff = 0.0;
      for (var j = 0; j < halfLen; j++) {
        final delta = samples[j] - samples[j + tau];
        diff += delta * delta;
      }
      runningSum += diff;
      cmnd[tau] = runningSum == 0 ? 1.0 : diff * tau / runningSum;
    }

    // 3. Umbral absoluto + mínimo local
    var tauEstimate = -1;
    for (var tau = minTau; tau < maxTau; tau++) {
      if (cmnd[tau] < threshold) {
        while (tau + 1 < maxTau && cmnd[tau + 1] < cmnd[tau]) {
          tau++;
        }
        tauEstimate = tau;
        break;
      }
    }

    // Fallback al mínimo global si es suficientemente periódico
    if (tauEstimate == -1) {
      var minVal = double.infinity;
      for (var tau = minTau; tau < maxTau; tau++) {
        if (cmnd[tau] < minVal) {
          minVal = cmnd[tau];
          tauEstimate = tau;
        }
      }
      if (minVal > 0.35 || tauEstimate == -1) {
        return PitchReading.silent;
      }
    }

    // 4. Interpolación parabólica
    var betterTau = tauEstimate.toDouble();
    if (tauEstimate > 1 && tauEstimate < maxTau) {
      final s0 = cmnd[tauEstimate - 1];
      final s1 = cmnd[tauEstimate];
      final s2 = cmnd[tauEstimate + 1];
      final denom = 2 * (2 * s1 - s2 - s0);
      if (denom.abs() > 1e-9) {
        betterTau += (s2 - s0) / denom;
      }
    }

    if (betterTau <= 0) return PitchReading.silent;
    final hz = sampleRate / betterTau;
    if (hz < minFrequency || hz > maxFrequency) {
      return PitchReading.silent;
    }

    final midiDouble = MusicTheory.frequencyToMidiDouble(hz);
    final nearestMidi = midiDouble.round();
    final cents = (midiDouble - nearestMidi) * 100.0;

    return PitchReading(
      frequencyHz: hz,
      midiNote: nearestMidi,
      noteName: MusicTheory.midiToNoteName(nearestMidi),
      centsOffset: cents,
      rms: rms,
      isVoiced: true,
    );
  }
}
