# Learning Music App

A mobile **ear training and aural skills** app built with **Flutter**. It features a warm, organic design (light "Sand" and dark "Warm Charcoal" themes), real-time polyphonic PCM/WAV audio synthesis, and live vocal pitch detection.

---

## Training modules

- **Melodic Dictation**: 1–3 voice phrases on an interactive staff, with progressive and free-composition modes.
- **Rhythmic Dictation**: simple and compound meters (`2/4`, `3/4`, `4/4`, `6/8`, `9/8`, `12/8`), real note and rest figures (whole to sixteenth, plus dotted values), and thetic, anacrustic or acephalous starts.
- **Vocal Intonation**: real-time pitch detection (YIN algorithm) with **Magnetic Orb** and **Tuning River** visualizers. The microphone is stopped automatically when the reference tone plays.
- **Intervals**: ear identification, written answers on a touch piano, and visual reading, with configurable series (minimum of 10 intervals).
- **Scales and Modes**: build scale formulas by distance (`T`, `ST`, `1½T`), adjustable listening speed (fast / slow) and guided vocal practice.
- **Chord Progressions**: 4-voice progressions with voice leading, uppercase Roman numeral notation, and a circle-of-fifths key selector with relative keys.
- **Spatial Metronome**: visual conductor patterns (2, 3 and 4 beats) and rhythmic subdivision.
- **Challenges and Calendar**: create and import shareable dictations through Base64URL codes/links, plus a study agenda with daily goals and local reminders.

---

## Architecture

The project follows **Clean Architecture (feature-driven)** with MVI state management through **`flutter_commander` (`^1.1.0`)**. Entities, repositories, use cases, states, intents, effects and commands live in separate single-responsibility files:

```text
lib/
├── core/
│   ├── ads/                  # Google Mobile Ads integration
│   ├── audio/                # PCM/WAV synthesizer, AudioSynthService, YIN detector
│   ├── di/                   # Lightweight service container (AppServicesScope)
│   ├── domain/               # Shared models and contracts (MusicModule, Result)
│   ├── music/                # Music theory engine: scales, chords, intervals
│   ├── notifications/        # Local practice reminders
│   ├── router/               # Declarative navigation with go_router
│   ├── theme/                # Organic palette, typography, spacing, ThemeCommander
│   └── widgets/              # Atomic design (OrganicCard, HapticButton, EditActionBar, PracticeScaffold)
└── features/
    ├── calendar/             # domain / data / presentation (PracticeCommander)
    ├── challenges/           # domain / data / presentation (ChallengesCommander)
    ├── chords/               # domain / presentation
    ├── home/                 # Home, Practice hub and Splash
    ├── intervals/            # domain / presentation
    ├── intonation/           # presentation (Magnetic Orb and Tuning River)
    ├── melodic/              # domain / presentation
    ├── metronome/            # presentation (spatial beat pattern)
    ├── rhythm/               # domain / presentation
    └── scales/               # domain / presentation
```

---

## Tech stack

| Technology | Purpose |
|---|---|
| Flutter / Dart `^3.12.0` | Cross-platform UI framework |
| `flutter_commander` `^1.1.0` | MVI state management based on Commands and Intents |
| `go_router` `^14.8.1` | Declarative navigation with a persistent shell |
| `audioplayers` `^6.1.0` | Playback of synthesized PCM/WAV buffers |
| `record` `^7.0.0` | Live PCM audio capture for vocal pitch detection |
| `shared_preferences` `^2.5.2` | Local persistence for progress, goals, theme and challenges |
| `flutter_local_notifications` `^18.0.1` | Scheduled study reminders |
| `google_mobile_ads` `^9.0.0` | Banner and interstitial ads |
| `share_plus` `^10.1.4` | Sharing challenges via code/link |

---

## Getting started

```bash
flutter pub get
dart analyze
flutter test
flutter run
```

### Android release signing

Signing secrets (`android/key.properties`, `*.jks`, `*.keystore`) are excluded from the repository via `.gitignore`. To build a production bundle locally, configure `android/key.properties` with your own keystore before building.
