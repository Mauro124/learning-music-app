import 'package:meta/meta.dart';

import '../../../../core/music/music_theory.dart';

@immutable
class IntervalQuestion {
  const IntervalQuestion({
    required this.baseMidi,
    required this.secondMidi,
    required this.actualDirection,
    required this.interval,
  });

  final int baseMidi;
  final int secondMidi;
  final int actualDirection; // 1, -1, 0
  final MusicalInterval interval;
}
