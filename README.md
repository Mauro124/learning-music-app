# Learning Music App

Aplicación móvil de **audioperceptiva y entrenamiento auditivo** desarrollada con **Flutter**, diseño orgánico (modo claro Arena y modo oscuro Carbón cálido), síntesis de audio polifónica PCM/WAV en tiempo real y detección de afinación vocal.

---

## Módulos principales

- **Dictados Melódicos**: frases de 1 a 3 voces sobre pentagrama interactivo, modos progresivo y composición libre.
- **Dictados Rítmicos**: compases simples y compuestos (`2/4`, `3/4`, `4/4`, `6/8`, `9/8`, `12/8`), figuras y silencios reales (redonda a semicorchea + puntillo) e inicio tético, anacrúsico o acéfalo.
- **Entonación Vocal**: detección de frecuencia en tiempo real (algoritmo YIN) con visualizadores **Orbe Magnético** y **Río de afinación**, más apagado automático del micrófono al reproducir referencias.
- **Intervalos**: práctica auditiva, escritura en piano táctil continuo y lectura visual con series configurables (mínimo 10 intervalos).
- **Escalas y Modos**: construcción interactiva de fórmulas por distancias (`T`, `ST`, `1½T`), control de velocidad de escucha (rápida/lenta) y práctica vocal guiada.
- **Enlaces de Acordes**: progresiones armónicas a 4 voces con conducción de voces, cifrado romano en mayúsculas y selector de tonalidades mediante círculo de quintas con relativas.
- **Metrónomo Espacial**: marcación visual de director (2, 3 y 4 tiempos) y subdivisión rítmica.
- **Desafíos y Calendario**: creación e importación de dictados compartibles vía códigos/enlaces Base64URL y agenda de estudio con metas diarias y recordatorios locales.

---

## Arquitectura

El proyecto sigue **Clean Architecture (Feature-Driven)** y manejo de estado MVI con **`flutter_commander` (`^1.1.0`)**, separando entidades, repositorios, casos de uso, estados, intents, efectos y comandos en archivos individuales de responsabilidad única:

```text
lib/
├── core/
│   ├── ads/                  # Integración Google Mobile Ads
│   ├── audio/                # Sintetizador PCM/WAV, AudioSynthService y detector YIN
│   ├── di/                   # Contenedor ligero de servicios (AppServicesScope)
│   ├── domain/               # Modelos y contratos transversales (MusicModule, Result)
│   ├── music/                # Motor de teoría musical, escalas, acordes e intervalos
│   ├── notifications/        # Recordatorios locales de práctica
│   ├── router/               # Navegación declarativa con go_router
│   ├── theme/                # Paleta orgánica, tipografía, espaciado y ThemeCommander
│   └── widgets/              # Diseño atómico (OrganicCard, HapticButton, EditActionBar, PracticeScaffold)
└── features/
    ├── calendar/             # domain / data / presentation (PracticeCommander)
    ├── challenges/           # domain / data / presentation (ChallengesCommander)
    ├── chords/               # domain / presentation
    ├── home/                 # Inicio, Practicar y Splash
    ├── intervals/            # domain / presentation
    ├── intonation/           # presentation (Orbe Magnético y Río de afinación)
    ├── melodic/              # domain / presentation
    ├── metronome/            # presentation (Marcación espacial)
    ├── rhythm/               # domain / presentation
    └── scales/               # domain / presentation
```

---

## Stack tecnológico

| Tecnología | Uso |
|---|---|
| Flutter / Dart `^3.12.0` | Framework UI multiplataforma |
| `flutter_commander` `^1.1.0` | Manejo de estado MVI basado en Commands e Intents |
| `go_router` `^14.8.1` | Navegación declarativa y rutas con shell persistente |
| `audioplayers` `^6.1.0` | Reproducción de buffers PCM/WAV sintetizados |
| `record` `^7.0.0` | Captura de audio PCM en vivo para afinación vocal |
| `shared_preferences` `^2.5.2` | Persistencia local de progreso, metas, tema y desafíos |
| `flutter_local_notifications` `^18.0.1` | Recordatorios programados de estudio |
| `google_mobile_ads` `^9.0.0` | Banners e intersticiales |
| `share_plus` `^10.1.4` | Compartir desafíos por código/enlace |

---

## Primeros pasos

```bash
flutter pub get
dart analyze
flutter test
flutter run
```

### Firma de release (Android)

Los secretos de firma (`android/key.properties`, `*.jks`, `*.keystore`) están excluidos del repositorio mediante `.gitignore`. Para generar un bundle de producción local, configura `android/key.properties` con tu keystore antes de compilar.
