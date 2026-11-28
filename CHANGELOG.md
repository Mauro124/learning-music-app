# Changelog

All notable changes to this project are documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [1.0.0] - 2026-11-28

### Added
- **Ear training modules**: Melodic Dictation (1–3 voices), Rhythmic Dictation (simple and compound meters, real rests and dotted values), Vocal Intonation (live YIN detector with Magnetic Orb and Tuning River), Intervals (continuous touch piano and series of 10+), Scales and Modes (build by `T`/`ST`/`1½T` and listening speed), Chord Progressions (4 voices, uppercase Roman numerals and circle of fifths with relative keys) and Spatial Metronome.
- **Challenges and agenda**: shareable challenges via Base64URL (`ChallengesCommander`) and a study calendar with daily goals, streak and local notifications (`PracticeCommander`).
- **Audio synthesis and microphone**: `PcmWavSynth` engine with configurable timbres (acoustic piano, electric piano, warm organ) and YIN vocal detection.
- **Promotional assets**: icon, feature graphic, Play Store screenshots and A5/A4 v2 street flyers with QR code in `play_store_assets/`.
- **Unit and widget tests**: coverage for music engines, `ThemeCommander`, `PracticeCommander`, `ChallengesCommander`, domain use cases and main navigation.

### Changed
- **State management and architecture**: full migration from `flutter_riverpod` to **`flutter_commander` (`^1.1.0`)**, with granular per-file separation across `domain` (`entities`, `repositories`, `usecases`), `data` (`repositories`) and `presentation` (`commander`, `state`, `intents`, `effects`, `commands`) layers.
- **UI consistency**:
  - Reduced `OrganicCard` padding (`16px` horizontal × `14px` vertical) and tightened `HomeScreen` spacing.
  - Unified `Undo` and `Clear` actions through the shared `EditActionBar` component (compact ghost `HapticButton`) across Scales, Melodic and Rhythm.
  - Moved the `Magnetic Orb / Tuning River` selector to the top of `IntonationScreen`.
  - The exercise settings button in `PracticeScaffold` is now icon-only, consistent with the back button.
- **No mocked data**: peer challenges now start empty; the "Peer challenges" section on Home and the "Received and sent" list on Challenges are hidden when there are none.

### Fixed
- Microphone now stops automatically in `IntonationScreen` when the reference tone plays.
- Guarded `LoadPracticeCommand` and `SetMasterVolumeCommand` against missing native audio channels in test/headless environments.
- Removed a 1px overflow in the horizontal cards of `HomeScreen`.
- `ChallengeDetailScreen` no longer throws when a challenge code is not found; it shows a "Challenge not found" message instead.
