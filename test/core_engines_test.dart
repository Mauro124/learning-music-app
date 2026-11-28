import 'dart:math' as math;
import 'dart:typed_data';

import 'package:audioperspectiva_app/core/ads/ad_config.dart';
import 'package:audioperspectiva_app/core/ads/ad_service.dart';
import 'package:audioperspectiva_app/core/audio/pcm_wav_synth.dart';
import 'package:audioperspectiva_app/core/audio/yin_pitch_detector.dart';
import 'package:audioperspectiva_app/core/music/music_theory.dart';
import 'package:audioperspectiva_app/features/challenges/domain/challenge_models.dart';
import 'package:audioperspectiva_app/features/melodic/domain/melodic_models.dart';
import 'package:audioperspectiva_app/features/rhythm/domain/rhythm_models.dart';
import 'package:flutter_test/flutter_test.dart';

Float64List _sineWave(
  double freqHz, {
  int sampleRate = 44100,
  int length = 2048,
}) {
  final buf = Float64List(length);
  for (var i = 0; i < length; i++) {
    buf[i] = 0.5 * math.sin(2 * math.pi * freqHz * i / sampleRate);
  }
  return buf;
}

void main() {
  test(
    'YinPitchDetector detecta 440 Hz (La4) y 261.63 Hz (Do4) con precisión',
    () {
      final la4 = YinPitchDetector.detect(_sineWave(440.0));
      expect(la4.isVoiced, isTrue);
      expect(la4.midiNote, 69);
      expect(la4.noteName, 'La4');
      expect(la4.centsOffset.abs(), lessThan(5.0));

      final do4 = YinPitchDetector.detect(_sineWave(261.6256));
      expect(do4.isVoiced, isTrue);
      expect(do4.midiNote, 60);
      expect(do4.noteName, 'Do4');
      expect(do4.centsOffset.abs(), lessThan(5.0));

      final silence = YinPitchDetector.detect(Float64List(2048));
      expect(silence.isVoiced, isFalse);
    },
  );

  test('PcmWavSynth genera header RIFF/WAVE válido para distintos timbres', () {
    for (final timbre in InstrumentTimbre.values) {
      final single = PcmWavSynth.synthesizePianoNote(69, timbre: timbre);
      expect(single.length, greaterThan(44));
      expect(String.fromCharCodes(single.sublist(0, 4)), 'RIFF');
      expect(String.fromCharCodes(single.sublist(8, 12)), 'WAVE');
    }

    final poly = PcmWavSynth.synthesizeSequence([
      const SynthNoteEvent(midi: 60, startSec: 0, durationSec: 0.4),
      const SynthNoteEvent(midi: 64, startSec: 0, durationSec: 0.4),
      const SynthNoteEvent(midi: 67, startSec: 0, durationSec: 0.4),
    ]);
    expect(poly.length, greaterThan(44));
    expect(String.fromCharCodes(poly.sublist(0, 4)), 'RIFF');
  });

  test(
    'VoiceLeadingEngine genera 4, 6 y 8 acordes de 4 voces en 24 tonalidades',
    () {
      expect(MusicalKey.values.length, 24);
      for (final count in [4, 6, 8]) {
        final prog = VoiceLeadingEngine.generateProgression(
          key: MusicalKey.ebMinor,
          random: math.Random(42),
          chordCount: count,
        );
        expect(prog.length, count);
        for (final chord in prog) {
          expect(chord.voicesMidi.length, 4);
          expect(chord.voicesMidi[0], lessThan(chord.voicesMidi[1]));
          expect(chord.voicesMidi[1], lessThan(chord.voicesMidi[2]));
          expect(chord.voicesMidi[2], lessThan(chord.voicesMidi[3]));
        }
      }
    },
  );

  test(
    'RhythmNotationEngine valida compases completos, incompletos y excedidos',
    () {
      final valid = [
        const RhythmToken(type: RhythmFigureType.half),
        const RhythmToken(type: RhythmFigureType.half),
        const RhythmToken(type: RhythmFigureType.quarter),
        const RhythmToken(type: RhythmFigureType.quarter),
        const RhythmToken(type: RhythmFigureType.half),
      ];
      expect(
        RhythmNotationEngine.validateBars(valid, MeterSignature.fourFour),
        isNull,
      );

      final incomplete = [const RhythmToken(type: RhythmFigureType.quarter)];
      expect(
        RhythmNotationEngine.validateBars(incomplete, MeterSignature.fourFour),
        isNotNull,
      );

      final overflow = [
        const RhythmToken(type: RhythmFigureType.half),
        const RhythmToken(type: RhythmFigureType.half),
        const RhythmToken(type: RhythmFigureType.quarter),
      ];
      expect(
        RhythmNotationEngine.validateBars(overflow, MeterSignature.fourFour),
        isNotNull,
      );
    },
  );

  test('PeerChallenge serializa y decodifica round-trip en Base64URL', () {
    const challenge = PeerChallenge(
      code: 'SOL-482',
      title: 'Prueba',
      authorName: 'Mateo',
      message: 'Hola',
      kind: ChallengeKind.rhythm,
      meterOrKeyLabel: '6/8',
      bpm: 76,
      maxListens: 5,
      timeLimitSeconds: 120,
      voiceCount: 2,
      payloadIds: ['quarter*', 'eighth'],
      voicePayloads: [
        ['quarter*', 'eighth'],
        ['quarter*', 'eighthRest'],
      ],
    );

    final decoded = PeerChallenge.decodeFromCodeOrLink(challenge.shareLink);
    expect(decoded, isNotNull);
    expect(decoded!.code, 'SOL-482');
    expect(decoded.timeLimitSeconds, 120);
    expect(decoded.voiceCount, 2);
    expect(decoded.resolvedVoices.length, 2);
  });

  test(
    'AdConfig expone IDs válidos y AdService ejecuta onComplete al salir',
    () async {
      AdConfig.disableForTests = true;
      expect(AdConfig.isSupportedPlatform, isFalse);
      expect(AdConfig.bannerUnitId, isNotEmpty);
      expect(AdConfig.exitInterstitialUnitId, isNotEmpty);

      final adService = AdService();
      var exited = false;
      await adService.showExitInterstitialOnce(onComplete: () => exited = true);
      expect(exited, isTrue);
      adService.dispose();
    },
  );

  test('MusicTheory.spellScaleNotes respeta enarmonías correctas', () {
    final fMajor = MusicTheory.spellScaleNotes(65, ScaleType.major);
    expect(fMajor, ['Fa', 'Sol', 'La', 'Sib', 'Do', 'Re', 'Mi', 'Fa']);

    final cHarm = MusicTheory.spellScaleNotes(60, ScaleType.harmonicMinor);
    expect(cHarm, ['Do', 'Re', 'Mib', 'Fa', 'Sol', 'Lab', 'Si', 'Do']);

    final cPhryg = MusicTheory.spellScaleNotes(60, ScaleType.phrygian);
    expect(cPhryg, ['Do', 'Reb', 'Mib', 'Fa', 'Sol', 'Lab', 'Sib', 'Do']);
  });

  test(
    'VoiceLeadingEngine respeta allowedRomans y PcmWavSynth genera checkChime',
    () {
      final prog = VoiceLeadingEngine.generateProgression(
        key: MusicalKey.cMajor,
        random: math.Random(1),
        chordCount: 6,
        allowedRomans: {'I', 'IV', 'V'},
      );
      expect(prog.length, 6);
      for (final c in prog) {
        expect({'I', 'IV', 'V'}.contains(c.romanNumeral), isTrue);
      }

      final chime = PcmWavSynth.synthesizeCheckChime();
      expect(chime.length, greaterThan(44));
      expect(String.fromCharCodes(chime.sublist(0, 4)), 'RIFF');
    },
  );

  test(
    'RhythmNotationEngine genera y valida 3 compases con anacrusis y acéfalo',
    () {
      final ana = RhythmNotationEngine.generateDictation(
        meter: MeterSignature.fourFour,
        difficulty: RhythmDifficulty.basic,
        random: math.Random(7),
        bars: 3,
        startType: RhythmStartType.anacrusis,
      );
      expect(
        RhythmNotationEngine.validateBars(
          ana,
          MeterSignature.fourFour,
          expectedBars: 3,
          startType: RhythmStartType.anacrusis,
        ),
        isNull,
      );

      final ace = RhythmNotationEngine.generateDictation(
        meter: MeterSignature.fourFour,
        difficulty: RhythmDifficulty.basic,
        random: math.Random(7),
        bars: 3,
        startType: RhythmStartType.acephalous,
      );
      expect(ace.first.type.isRest, isTrue);
      expect(
        RhythmNotationEngine.validateBars(
          ace,
          MeterSignature.fourFour,
          expectedBars: 3,
          startType: RhythmStartType.acephalous,
        ),
        isNull,
      );
    },
  );

  test(
    'MelodicProgressiveSpec y MelodicGenerator respetan saltos y compases',
    () {
      final lvl1 = MelodicProgressiveSpec.forLevel(1);
      expect(lvl1.key, MusicalKey.cMajor);
      expect(lvl1.voiceCount, 1);
      expect(lvl1.meter, MeterSignature.twoFour);
      expect(lvl1.bars, 2);
      expect(lvl1.maxLeap, MelodicMaxLeap.stepwise);

      final lvl4 = MelodicProgressiveSpec.forLevel(4);
      expect(lvl4.key.isMinor, isTrue);
      expect(lvl4.meter, MeterSignature.sixEight);

      final lvl5 = MelodicProgressiveSpec.forLevel(5);
      expect(lvl5.voiceCount, 2);

      final lvl6 = MelodicProgressiveSpec.forLevel(6);
      expect(lvl6.bars, 3);
      expect(lvl6.maxLeap, MelodicMaxLeap.octave);

      final dictation = MelodicGenerator.generate(
        key: MusicalKey.cMajor,
        voiceCount: 2,
        meter: MeterSignature.threeFour,
        bars: 3,
        maxLeap: MelodicMaxLeap.stepwise,
        random: math.Random(11),
      );
      expect(dictation.beats, 9);
      expect(dictation.bars, 3);
      expect(dictation.voicesMidi.length, 2);

      final pool = MusicalKey.cMajor.diatonicNotesInRange(60, 79);
      final line0 = dictation.voicesMidi.first;
      expect(line0.length, 9);
      for (var i = 1; i < line0.length; i++) {
        final prevIdx = pool.indexOf(line0[i - 1]);
        final currIdx = pool.indexOf(line0[i]);
        expect((currIdx - prevIdx).abs(), lessThanOrEqualTo(1));
      }
    },
  );
}
