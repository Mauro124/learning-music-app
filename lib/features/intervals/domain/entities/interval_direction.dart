enum IntervalDirection {
  ascending('Ascendente'),
  descending('Descendente'),
  harmonic('Armónico'),
  mixed('Mixto');

  const IntervalDirection(this.label);
  final String label;
}
