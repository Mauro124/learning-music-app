# Changelog

Todos los cambios notables de este proyecto se documentan en este archivo.

El formato está basado en [Keep a Changelog](https://keepachangelog.com/es-ES/1.1.0/), y este proyecto adhiere a [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [1.0.0] - 2026-11-28

### Added
- **Módulos de entrenamiento auditivo**: Dictados Melódicos (1–3 voces), Dictados Rítmicos (simples y compuestos, silencios reales y puntillo), Entonación Vocal (detector YIN en vivo con Orbe Magnético y Río de afinación), Intervalos (piano táctil continuo y series de 10+), Escalas y Modos (construcción por `T`/`ST`/`1½T` y velocidad de escucha), Enlaces de Acordes (4 voces, cifrado romano en mayúsculas y círculo de quintas con relativas) y Metrónomo Espacial.
- **Desafíos y Agenda**: sistema de desafíos compartibles vía Base64URL (`ChallengesCommander`) y calendario de estudio con metas diarias, racha y notificaciones locales (`PracticeCommander`).
- **Síntesis de audio y micrófono**: motor `PcmWavSynth` con timbres configurables (piano acústico, piano eléctrico, órgano cálido) y detección vocal YIN.
- **Assets promocionales**: icono, feature graphic, capturas de Play Store y flyers A5/A4 v2 con código QR en `play_store_assets/`.
- **Tests unitarios y de widgets**: cobertura de motores musicales, `ThemeCommander`, `PracticeCommander`, `ChallengesCommander`, casos de uso de dominio y navegación principal.

### Changed
- **Manejo de estado y arquitectura**: migración completa de `flutter_riverpod` a **`flutter_commander` (`^1.1.0`)** con separación granular por archivo en capas `domain` (`entities`, `repositories`, `usecases`), `data` (`repositories`) y `presentation` (`commander`, `state`, `intents`, `effects`, `commands`).
- **Consistencia de UI**:
  - Reducción de padding en `OrganicCard` (`16px` horizontal × `14px` vertical) y ajuste de espaciado en `HomeScreen`.
  - Unificación de acciones `Deshacer` y `Limpiar` mediante el componente compartido `EditActionBar` (`HapticButton` ghost compacto) en Escalas, Melódicos y Rítmicos.
  - Reubicación del selector `Orbe Magnético / Río de afinación` en la parte superior de `IntonationScreen`.

### Fixed
- Apagado automático del micrófono en `IntonationScreen` al reproducir la referencia sonora.
- Protección en `LoadPracticeCommand` y `SetMasterVolumeCommand` para evitar bloqueos por ausencia de canales nativos de audio en entornos de test/headless.
- Eliminación de overflow de 1px en tarjetas horizontales de `HomeScreen`.
