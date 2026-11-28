/// Grupos de color pastel orgánicos para identificación visual inmediata.
enum ModuleAccentGroup {
  rhythmAndMetronome,
  melodic,
  intonationAndScales,
  intervalsAndChords,
  challenges,
}

/// Módulos funcionales de entrenamiento auditivo y audioperceptiva.
enum MusicModule {
  metronome(
    title: 'Metrónomo',
    subtitle: 'Marcación espacial en 2, 3 y 4 tiempos',
    routePath: '/practice/metronome',
    accentGroup: ModuleAccentGroup.rhythmAndMetronome,
    estimatedMinutes: 5,
  ),
  rhythm(
    title: 'Dictados Rítmicos',
    subtitle: 'Figuras, silencios y compases simples o compuestos',
    routePath: '/practice/rhythm',
    accentGroup: ModuleAccentGroup.rhythmAndMetronome,
    estimatedMinutes: 8,
  ),
  melodic(
    title: 'Dictados Melódicos',
    subtitle: 'Dictados progresivos en 1, 2 o 3 voces',
    routePath: '/practice/melodic',
    accentGroup: ModuleAccentGroup.melodic,
    estimatedMinutes: 10,
  ),
  intonation(
    title: 'Entonación Vocal',
    subtitle: 'Afinación en tiempo real con micrófono',
    routePath: '/practice/intonation',
    accentGroup: ModuleAccentGroup.intonationAndScales,
    estimatedMinutes: 7,
  ),
  scales(
    title: 'Escalas y Modos',
    subtitle: 'Reconocimiento auditivo y entonación por grados',
    routePath: '/practice/scales',
    accentGroup: ModuleAccentGroup.intonationAndScales,
    estimatedMinutes: 8,
  ),
  intervals(
    title: 'Intervalos',
    subtitle: 'Ascendentes, descendentes y armónicos',
    routePath: '/practice/intervals',
    accentGroup: ModuleAccentGroup.intervalsAndChords,
    estimatedMinutes: 6,
  ),
  chords(
    title: 'Enlaces de Acordes',
    subtitle: 'Progresiones armónicas a 4 voces',
    routePath: '/practice/chords',
    accentGroup: ModuleAccentGroup.intervalsAndChords,
    estimatedMinutes: 9,
  ),
  challenges(
    title: 'Desafíos',
    subtitle: 'Dictados compartidos entre compañeros',
    routePath: '/challenges',
    accentGroup: ModuleAccentGroup.challenges,
    estimatedMinutes: 5,
  );

  const MusicModule({
    required this.title,
    required this.subtitle,
    required this.routePath,
    required this.accentGroup,
    required this.estimatedMinutes,
  });

  final String title;
  final String subtitle;
  final String routePath;
  final ModuleAccentGroup accentGroup;
  final int estimatedMinutes;

  /// Módulos que pertenecen al hub de práctica individual.
  static const List<MusicModule> practiceModules = <MusicModule>[
    metronome,
    rhythm,
    melodic,
    intonation,
    scales,
    intervals,
    chords,
  ];
}
