import 'dart:math' as math;

import 'package:meta/meta.dart';

/// Compases soportados por el metrónomo espacial y dictados rítmicos.
enum MeterSignature {
  twoFour('2/4', 2, 2, false, 2.0),
  threeFour('3/4', 3, 2, false, 3.0),
  fourFour('4/4', 4, 2, false, 4.0),
  sixEight('6/8', 2, 3, true, 3.0),
  nineEight('9/8', 3, 3, true, 4.5),
  twelveEight('12/8', 4, 3, true, 6.0);

  const MeterSignature(
    this.label,
    this.beatsPerBar,
    this.subdivisionsPerBeat,
    this.isCompound,
    this.barDurationInQuarters,
  );

  final String label;
  final int beatsPerBar;
  final int subdivisionsPerBeat;
  final bool isCompound;
  final double barDurationInQuarters;
}

/// Utilidades de teoría musical, enarmonías, escalas, intervalos, rangos vocales y voice leading.
abstract final class MusicTheory {
  static const List<String> noteNamesSharp = <String>[
    'Do',
    'Do#',
    'Re',
    'Re#',
    'Mi',
    'Fa',
    'Fa#',
    'Sol',
    'Sol#',
    'La',
    'La#',
    'Si',
  ];

  static const List<String> noteNamesFlat = <String>[
    'Do',
    'Reb',
    'Re',
    'Mib',
    'Mi',
    'Fa',
    'Solb',
    'Sol',
    'Lab',
    'La',
    'Sib',
    'Si',
  ];

  static const List<String> _diatonicLetters = <String>[
    'Do',
    'Re',
    'Mi',
    'Fa',
    'Sol',
    'La',
    'Si',
  ];

  static const List<int> _diatonicNaturalPcs = <int>[0, 2, 4, 5, 7, 9, 11];

  static double midiToFrequency(int midi) {
    return 440.0 * math.pow(2.0, (midi - 69) / 12.0);
  }

  static double frequencyToMidiDouble(double hz) {
    if (hz <= 0) return 0;
    return 69.0 + 12.0 * (math.log(hz / 440.0) / math.ln2);
  }

  static String midiToNoteName(int midi, {bool preferFlats = false}) {
    final pc = ((midi % 12) + 12) % 12;
    final octave = (midi ~/ 12) - 1;
    final name = preferFlats ? noteNamesFlat[pc] : noteNamesSharp[pc];
    return '$name$octave';
  }

  static String pitchClassName(int midi, {bool preferFlats = false}) {
    final pc = ((midi % 12) + 12) % 12;
    return preferFlats ? noteNamesFlat[pc] : noteNamesSharp[pc];
  }

  static double centsBetween(double frequencyHz, double targetHz) {
    if (frequencyHz <= 0 || targetHz <= 0) return 0;
    return 1200.0 * (math.log(frequencyHz / targetHz) / math.ln2);
  }

  /// Deletrea una escala respetando las enarmonías diatónicas correctas
  /// (una letra por grado en escalas heptatónicas).
  static List<String> spellScaleNotes(
    int rootMidi,
    ScaleType scale, {
    bool preferFlats = false,
  }) {
    final notes = scale.notesFromRoot(rootMidi);
    final rootPc = ((rootMidi % 12) + 12) % 12;

    // Para escalas pentatónicas y blues (no heptatónicas) usar alteraciones idiomáticas
    if (scale.semitones.length != 8) {
      final useFlats =
          preferFlats ||
          scale == ScaleType.minorPentatonic ||
          scale == ScaleType.blues ||
          const {5, 10, 3, 8, 1}.contains(rootPc);
      return notes
          .map((m) => pitchClassName(m, preferFlats: useFlats))
          .toList();
    }

    // Encontrar letra inicial de la tónica
    var startLetterIdx = _diatonicNaturalPcs.indexOf(rootPc);
    if (startLetterIdx == -1) {
      // Tónica alterada: elegir bemol si preferFlats o si es tonalidad de bemoles
      final flatRoot = noteNamesFlat[rootPc];
      final sharpRoot = noteNamesSharp[rootPc];
      final chosen = preferFlats ? flatRoot : sharpRoot;
      startLetterIdx = _diatonicLetters.indexWhere((l) => chosen.startsWith(l));
      if (startLetterIdx == -1) startLetterIdx = 0;
    }

    final spelled = <String>[];
    for (var i = 0; i < notes.length; i++) {
      final targetPc = ((notes[i] % 12) + 12) % 12;
      final letterIdx = (startLetterIdx + i) % 7;
      final letter = _diatonicLetters[letterIdx];
      final naturalPc = _diatonicNaturalPcs[letterIdx];

      var diff = (targetPc - naturalPc) % 12;
      if (diff > 6) diff -= 12;

      final accidental = switch (diff) {
        0 => '',
        1 => '#',
        2 => '##',
        -1 => 'b',
        -2 => 'bb',
        _ => '',
      };

      spelled.add('$letter$accidental');
    }
    return spelled;
  }
}

/// Las 24 tonalidades completas (12 Mayores y 12 Menores).
enum MusicalKey {
  // 12 Mayores
  cMajor('Do M', 0, false, false),
  gMajor('Sol M', 7, false, false),
  dMajor('Re M', 2, false, false),
  aMajor('La M', 9, false, false),
  eMajor('Mi M', 4, false, false),
  bMajor('Si M', 11, false, false),
  fSharpMajor('Fa# M', 6, false, false),
  fMajor('Fa M', 5, false, true),
  bbMajor('Sib M', 10, false, true),
  ebMajor('Mib M', 3, false, true),
  abMajor('Lab M', 8, false, true),
  dbMajor('Reb M', 1, false, true),

  // 12 Menores
  aMinor('La m', 9, true, false),
  eMinor('Mi m', 4, true, false),
  bMinor('Si m', 11, true, false),
  fSharpMinor('Fa# m', 6, true, false),
  cSharpMinor('Do# m', 1, true, false),
  gSharpMinor('Sol# m', 8, true, false),
  ebMinor('Mib m', 3, true, true),
  dMinor('Re m', 2, true, true),
  gMinor('Sol m', 7, true, true),
  cMinor('Do m', 0, true, true),
  fMinor('Fa m', 5, true, true),
  bbMinor('Sib m', 10, true, true);

  const MusicalKey(this.label, this.tonicPc, this.isMinor, this.preferFlats);

  final String label;
  final int tonicPc;
  final bool isMinor;
  final bool preferFlats;

  static List<MusicalKey> get majorKeys =>
      values.where((k) => !k.isMinor).toList();

  static List<MusicalKey> get minorKeys =>
      values.where((k) => k.isMinor).toList();

  List<int> get scaleIntervals =>
      isMinor ? const [0, 2, 3, 5, 7, 8, 10] : const [0, 2, 4, 5, 7, 9, 11];

  /// Retorna notas MIDI diatónicas dentro de [minMidi, maxMidi].
  List<int> diatonicNotesInRange(int minMidi, int maxMidi) {
    final result = <int>[];
    final allowedPcs = scaleIntervals.map((i) => (tonicPc + i) % 12).toSet();
    for (var m = minMidi; m <= maxMidi; m++) {
      if (allowedPcs.contains(m % 12)) {
        result.add(m);
      }
    }
    return result;
  }

  /// Notas de la octava principal de la tonalidad empezando en [baseOctave].
  List<int> scaleMidisFromOctave(int baseOctave) {
    final base = (baseOctave + 1) * 12 + tonicPc;
    return scaleIntervals.map((offset) => base + offset).toList();
  }
}

enum ScaleType {
  major(
    'Mayor',
    [0, 2, 4, 5, 7, 9, 11, 12],
    ['T', 'T', 'S', 'T', 'T', 'T', 'S'],
    [2, 6],
    'Brillante y estable; 3ra mayor y 7ma sensible.',
  ),
  naturalMinor(
    'Menor Natural',
    [0, 2, 3, 5, 7, 8, 10, 12],
    ['T', 'S', 'T', 'T', 'S', 'T', 'T'],
    [2, 5, 6],
    'Melancólica; 3ra, 6ta y 7ma menores.',
  ),
  harmonicMinor(
    'Menor Armónica',
    [0, 2, 3, 5, 7, 8, 11, 12],
    ['T', 'S', 'T', 'T', 'S', 'T+S', 'S'],
    [5, 6],
    'Salto de 2da aumentada entre 6ta menor y 7ma sensible.',
  ),
  melodicMinor(
    'Menor Melódica',
    [0, 2, 3, 5, 7, 9, 11, 12],
    ['T', 'S', 'T', 'T', 'T', 'T', 'S'],
    [2, 5, 6],
    '3ra menor con 6ta y 7ma mayores ascendentes.',
  ),
  dorian(
    'Dórico',
    [0, 2, 3, 5, 7, 9, 10, 12],
    ['T', 'S', 'T', 'T', 'T', 'S', 'T'],
    [5],
    'Modo menor caracterizado por su 6ta mayor.',
  ),
  phrygian(
    'Frigio',
    [0, 1, 3, 5, 7, 8, 10, 12],
    ['S', 'T', 'T', 'T', 'S', 'T', 'T'],
    [1],
    'Color español/oscuro por su 2da menor.',
  ),
  lydian(
    'Lidio',
    [0, 2, 4, 6, 7, 9, 11, 12],
    ['T', 'T', 'T', 'S', 'T', 'T', 'S'],
    [3],
    'Luminoso y abierto por su 4ta aumentada.',
  ),
  mixolydian(
    'Mixolidio',
    [0, 2, 4, 5, 7, 9, 10, 12],
    ['T', 'T', 'S', 'T', 'T', 'S', 'T'],
    [6],
    'Carácter mayor con 7ma menor.',
  ),
  majorPentatonic(
    'Pentatónica Mayor',
    [0, 2, 4, 7, 9, 12],
    ['T', 'T', 'T+S', 'T', 'T+S'],
    [2, 4],
    '5 sonidos sin semitonos; abierta y cantable.',
  ),
  minorPentatonic(
    'Pentatónica Menor',
    [0, 3, 5, 7, 10, 12],
    ['T+S', 'T', 'T', 'T+S', 'T'],
    [1, 4],
    'Base del blues y rock; 3ra menor y 7ma menor.',
  ),
  blues(
    'Escala de Blues',
    [0, 3, 5, 6, 7, 10, 12],
    ['T+S', 'T', 'S', 'S', 'T+S', 'T'],
    [3],
    'Pentatónica menor con la nota blues (5ta disminuida).',
  );

  const ScaleType(
    this.label,
    this.semitones,
    this.stepLabels,
    this.characteristicIndices,
    this.hint,
  );

  final String label;
  final List<int> semitones;
  final List<String> stepLabels;
  final List<int> characteristicIndices;
  final String hint;

  List<int> notesFromRoot(int rootMidi) =>
      semitones.map((s) => rootMidi + s).toList();
}

enum MusicalInterval {
  minorSecond('2m', 'Segunda menor', 1),
  majorSecond('2M', 'Segunda mayor', 2),
  minorThird('3m', 'Tercera menor', 3),
  majorThird('3M', 'Tercera mayor', 4),
  perfectFourth('4J', 'Cuarta justa', 5),
  tritone('4A/5d', 'Tritono', 6),
  perfectFifth('5J', 'Quinta justa', 7),
  minorSixth('6m', 'Sexta menor', 8),
  majorSixth('6M', 'Sexta mayor', 9),
  minorSeventh('7m', 'Séptima menor', 10),
  majorSeventh('7M', 'Séptima mayor', 11),
  octave('8J', 'Octava justa', 12);

  const MusicalInterval(this.shortLabel, this.fullName, this.semitones);

  final String shortLabel;
  final String fullName;
  final int semitones;
}

enum VocalRange {
  soprano('Soprano', 60, 79),
  contralto('Contralto', 55, 74),
  tenor('Tenor', 48, 67),
  baritoneBass('Barítono / Bajo', 43, 62);

  const VocalRange(this.label, this.minMidi, this.maxMidi);

  final String label;
  final int minMidi;
  final int maxMidi;
}

/// Acorde dentro de una progresión a 4 voces (Bajo, Tenor, Contralto, Soprano).
@immutable
class VoicedChord {
  const VoicedChord({required this.romanNumeral, required this.voicesMidi});

  final String romanNumeral;

  /// Lista ordenada de grave a agudo: [Bass, Tenor, Alto, Soprano].
  final List<int> voicesMidi;
}

/// Motor de conducción de voces a 4 partes con mínimo movimiento.
abstract final class VoiceLeadingEngine {
  static List<VoicedChord> generateProgression({
    required MusicalKey key,
    required math.Random random,
    int chordCount = 4,
    Set<String>? allowedRomans,
  }) {
    final defaultPool = key.isMinor
        ? const ['i', 'ii°', 'III', 'iv', 'V', 'V7', 'VI', 'vii°']
        : const ['I', 'ii', 'iii', 'IV', 'V', 'V7', 'vi', 'vii°'];

    final filtered = allowedRomans == null || allowedRomans.isEmpty
        ? defaultPool
        : defaultPool.where(allowedRomans.contains).toList();
    final pool = filtered.isEmpty ? defaultPool : filtered;

    final tonic = key.isMinor ? 'i' : 'I';
    final chosen = <String>[];

    if (allowedRomans == null) {
      final base4 = key.isMinor
          ? const [
              ['i', 'iv', 'V7', 'i'],
              ['i', 'VI', 'iv', 'V'],
              ['i', 'ii°', 'V7', 'i'],
              ['i', 'iv', 'VI', 'V7'],
            ]
          : const [
              ['I', 'IV', 'V7', 'I'],
              ['I', 'vi', 'IV', 'V'],
              ['I', 'ii', 'V7', 'I'],
              ['I', 'IV', 'ii', 'V7'],
            ];
      chosen.addAll(base4[random.nextInt(base4.length)]);
    } else if (pool.contains(tonic)) {
      chosen.add(tonic);
    }

    while (chosen.length < chordCount) {
      if (chosen.length == chordCount - 1 && pool.contains(tonic)) {
        chosen.add(tonic);
      } else {
        chosen.add(pool[random.nextInt(pool.length)]);
      }
    }

    final result = <VoicedChord>[];
    List<int>? prevUpper;

    for (final roman in chosen.take(chordCount)) {
      final pcs = _pitchClassesForRoman(roman, key);
      final bass = _chooseBass(pcs.first);
      final upperPcs = pcs.skip(1).toList();
      final upper = _chooseUpperVoices(upperPcs, bass, prevUpper);
      prevUpper = upper;
      result.add(
        VoicedChord(romanNumeral: roman, voicesMidi: <int>[bass, ...upper]),
      );
    }
    return result;
  }

  static List<int> _pitchClassesForRoman(String roman, MusicalKey key) {
    final tonic = key.tonicPc;
    final offsets = switch (roman) {
      'I' => [0, 4, 7],
      'i' => [0, 3, 7],
      'ii' => [2, 5, 9],
      'ii°' => [2, 5, 8],
      'iii' => [4, 7, 11],
      'III' => [3, 7, 10],
      'IV' => [5, 9, 0],
      'iv' => [5, 8, 0],
      'V' => [7, 11, 2],
      'V7' => [7, 11, 5],
      'vi' => [9, 0, 4],
      'VI' => [8, 0, 3],
      'vii°' => [11, 2, 5],
      _ => [0, 4, 7],
    };
    return offsets.map((o) => (tonic + o) % 12).toList();
  }

  static int _chooseBass(int bassPc) {
    var candidate = 36 + bassPc;
    while (candidate < 40) {
      candidate += 12;
    }
    while (candidate > 52) {
      candidate -= 12;
    }
    return candidate;
  }

  static List<int> _chooseUpperVoices(
    List<int> upperPcs,
    int bass,
    List<int>? prevUpper,
  ) {
    final rootPc = bass % 12;
    final pool = <int>[...upperPcs, rootPc];
    final candidates = <List<int>>[];

    final permutations = <List<int>>[
      [pool[0], pool[1], pool[2]],
      [pool[0], pool[2], pool[1]],
      [pool[1], pool[0], pool[2]],
      [pool[1], pool[2], pool[0]],
      [pool[2], pool[0], pool[1]],
      [pool[2], pool[1], pool[0]],
    ];

    for (final perm in permutations) {
      for (var tBase = 48; tBase <= 60; tBase += 12) {
        final t = tBase + perm[0];
        if (t <= bass + 3 || t < 50 || t > 64) continue;
        var a = t + ((perm[1] - (t % 12) + 12) % 12);
        if (a <= t) a += 12;
        if (a - t > 12 || a > 71) continue;
        var s = a + ((perm[2] - (a % 12) + 12) % 12);
        if (s <= a) s += 12;
        if (s - a > 12 || s > 77) continue;
        candidates.add([t, a, s]);
      }
    }

    if (candidates.isEmpty) {
      return [bass + 12, bass + 16, bass + 19];
    }

    if (prevUpper == null) {
      candidates.sort((a, b) => (a[2] - 69).abs().compareTo((b[2] - 69).abs()));
      return candidates.first;
    }

    candidates.sort((a, b) {
      final distA =
          (a[0] - prevUpper[0]).abs() +
          (a[1] - prevUpper[1]).abs() +
          (a[2] - prevUpper[2]).abs();
      final distB =
          (b[0] - prevUpper[0]).abs() +
          (b[1] - prevUpper[1]).abs() +
          (b[2] - prevUpper[2]).abs();
      return distA.compareTo(distB);
    });
    return candidates.first;
  }
}
