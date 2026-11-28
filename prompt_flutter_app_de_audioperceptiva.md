# Prompt Maestro: Aplicación Móvil de Audioperceptiva en Flutter

Actúa como un **Senior Flutter Architect** y **Lead Mobile UI/UX Designer** especializado en aplicaciones de bienestar (*wellness*), educación musical interactiva y procesamiento de audio en tiempo real.

Tu objetivo es diseñar y programar en **Flutter (Dart)** una aplicación móvil completa de **Audioperceptiva y Entrenamiento Auditivo** para iOS y Android.

---

## 1. Dirección Visual y UX (Crítico: Diseño Humano, Orgánico e Intuitivo)

**REGLA ESTRICTA DE DISEÑO:** Evita por completo el estilo genérico de "dashboard oscuro hecho con IA" (fondos azul petróleo oscuro, bordes finos de neón, grillas densas llenas de dropdowns y botones diminutos).

La interfaz debe sentirse como una **app moderna de salud mental y bienestar** (calma, luminosa, táctil, espaciosa y ultra intuitiva):

### Paleta de Colores (Warm Organic Light-First)
* **Fondo principal (Canvas):** Crema/arena muy suave (`#FAF8F5`) que descansa la vista durante sesiones largas de estudio.
* **Superficies / Tarjetas:** Blanco cálido (`#FFFFFF`) y piedra muy clara (`#F2EFE9`) con sombras difusas casi imperceptibles y bordes redondeados generosos (`BorderRadius.circular(24)` a `32`).
* **Tipografía principal (Tinta):** Carbón suave (`#1E2025`) para títulos y gris cálido (`#6B6E75`) para subtítulos. Nunca negro puro `#000000`.
* **Acentos pastel orgánicos por módulo (para reconocimiento visual inmediato):**
  * **Dictados Rítmicos y Metrónomo:** Terracota suave / Durazno (`#E88D67` sobre fondo `#FDF1EB`).
  * **Dictados Melódicos:** Verde Salvia (`#6B9E78` sobre fondo `#EEF6F0`).
  * **Entonación y Escalas (Voz):** Lavanda cálida (`#8E7CC3` sobre fondo `#F3F0FA`).
  * **Intervalos y Acordes:** Ámbar miel / Manteca (`#E6B34B` sobre fondo `#FCF6E8`).
  * **Desafíos con Compañeros:** Azul cielo sereno (`#5C9EAD` sobre fondo `#EDF6F8`).
* **Modo Oscuro opcional:** Si el usuario activa modo oscuro, usar tonos carbón cálido (`#161513` y `#22201D`), jamás azul marino neón.

### Tipografía y Ergonomía Móvil
* **Fuentes:** `Plus Jakarta Sans` o `Outfit` (pesos 600–700, tracking sutil) para títulos expresivos y números grandes; `DM Sans` o `Inter` para controles y lectura. Usar `FontFeature.tabularFigures()` en BPM, cents y estadísticas.
* **Una acción principal por pantalla (*Progressive Disclosure*):** Nunca satures la parte superior con 4 selectores y sliders. Coloca el ejercicio limpio en el centro y agrupa la configuración (compás, tonalidad, dificultad, BPM) en un botón discreto de "Ajustes" que abre un **Modal Bottom Sheet** redondeado y cómodo.
* **Navegación inferior flotante:** Barra tipo píldora flotante (*Floating Pill Bottom Navigation*) con 4 pestañas claras: **Inicio**, **Practicar**, **Desafíos**, **Calendario**.
* **Sensación táctil:** Integrar `HapticFeedback.lightImpact()` en pulsos del metrónomo, al tocar teclas del piano, y `HapticFeedback.mediumImpact()` al afinar una nota o completar un ejercicio.

---

## 2. Arquitectura Técnica Recomendada

* **Framework:** Flutter 3.x+ con Material 3 personalizado (sin estilos por defecto sin retocar).
* **Gestión de Estado:** `flutter_riverpod` (con `AsyncNotifier` / `Notifier`).
* **Navegación:** `go_router` con soporte para **Deep Links** (`app_links`) para abrir dictados compartidos por compañeros.
* **Persistencia Local:** `drift` (SQLite) o `isar` / `hive` para historial de práctica, rachas, agenda y dictados guardados offline.
* **Motor de Síntesis de Audio (Baja Latencia):**
  * Utilizar `flutter_midi_pro` (o `dart_melty_soundfont` + salida PCM de baja latencia) cargando un SoundFont `.sf2` liviano de **piano acústico cálido** + **marimba/woodblock** para ritmo y metrónomo.
  * Garantizar reproducción polifónica real (hasta 4–5 voces simultáneas) y programación precisa de tiempos (*lookahead scheduler*) sin *jitter*.
* **Motor de Micrófono y Detección de Altura (Pitch Detection):**
  * Captura de audio PCM en tiempo real (`record` o `flutter_audio_capture` a $44.1\text{ kHz}$, buffer de $2048$ muestras).
  * Ejecutar el algoritmo **YIN** o **McLeod Pitch Method (MPM)** dentro de un `Isolate` dedicado para calcular frecuencia fundamental ($f_0$), nota MIDI más cercana y desviación en *cents* ($\Delta c = 1200 \cdot \log_2(f / f_{\text{target}})$) a 60 FPS sin congelar la interfaz.
* **Backend para Desafíos entre Compañeros:**
  * **Supabase** o **Firebase Firestore** (esquema liviano) + generación de **código corto de 6 caracteres** y **Deep Link** compartible con `share_plus`. (Opcionalmente incluir fallback offline codificando el dictado en Base64URL dentro del enlace para que funcione incluso sin cuenta).

---

## 3. Módulos Funcionales Detallados

### Módulo 1: Pantalla de Inicio (Estilo Wellness Hub)
* Saludo cálido según la hora del día ("Buen día, [Nombre]"), resumen visual de racha diaria con un anillo orgánico de meta diaria (ej. "10 / 15 min hoy").
* Tarjeta destacada **"Sesión sugerida"** y carrusel horizontal de tarjetas grandes con ilustraciones vectoriales minimalistas para entrar en 1 toque a cada entrenamiento.
* Sección **"Desafíos de compañeros"** mostrando si alguien te mandó un dictado pendiente por resolver.

### Módulo 2: Metrónomo con Marcación Espacial (Visualización de Dirección)
Disponible tanto como herramienta independiente como integrada en la cabecera visual de los dictados rítmicos:
* **`CustomPainter` de Marcación Espacial (Gestos de Director):**
  * **2 tiempos (`2/4`, `6/8`):** Trayectoria curva vertical en 2 (descenso al *ictus* 1 con rebote lateral → ascenso y caída al 2).
  * **3 tiempos (`3/4`, `9/8`):** Triángulo clásico (1: abajo → 2: derecha → 3: arriba-centro).
  * **4 tiempos (`4/4`, `12/8`):** Cruz clásica de dirección (1: abajo → 2: izquierda → 3: derecha → 4: arriba).
* **Física y Visualización:**
  * Una esfera luminosa recorre la trayectoria con aceleración realista (*gravity easing*) marcando un destello suave y vibración háptica exactamente en cada *ictus* (vértice del pulso).
  * **Subdivisión visible:** Para compases binarios muestra 2 micro-pulsos y para **compases ternarios (`6/8`, `9/8`, `12/8`)** muestra **3 puntos orbitales** que se iluminan al unísono con la subdivisión ternaria.
  * Controles gestuales: *Tap Tempo* en un botón grande circular, rueda o slider suave de BPM (40–200) y acento configurable.

### Módulo 3: Dictados Rítmicos (Subdivisión Binaria y Ternaria)
* **Compases Simples (Binarios):** `2/4`, `3/4`, `4/4`.
* **Compases Compuestos (Subdivisión Ternaria):** `6/8` (2 pulsos de negra con puntillo), `9/8` (3 pulsos), `12/8` (4 pulsos).
* **Células rítmicas por nivel:**
  * *Binario:* negras, blancas, silencios, 2 corcheas, contratiempo, negra con puntillo + corchea, 4 semicorcheas, galopa, galopa inversa, síncopa.
  * *Ternario:* negra con puntillo, silencio de negra con puntillo, 3 corcheas, negra + corchea, corchea + negra, silencio de corchea + 2 corcheas, corchea + silencio + corchea, grupos con semicorcheas ternarias (saltillo/seisillo) en nivel avanzado.
* **Experiencia visual:**
  * Metrónomo espacial visible arriba durante la cuenta previa y la reproducción.
  * Compases mostrados como tarjetas táctiles limpias donde cada figura se dibuja en SVG nítido.
  * Botones: **Escuchar dictado**, **Escuchar mi respuesta**, **Deshacer**, **Verificar** y **Ver solución** con resaltado verde/terracota por célula.

### Módulo 4: Dictados Melódicos a 1, 2 o 3 Voces
* **Configuración (en Bottom Sheet):** Cantidad de voces (`1`, `2` o `3`), tonalidad (`Do M`, `Sol M`, `Fa M`, `Re M`, `Sib M`, `La m`, `Mi m`, `Re m`), extensión (`4`, `6` u `8` pulsos) y tempo.
* **Controles de Audio Polifónico:**
  * Botón de referencia de **Tónica / Cadencia inicial**.
  * **Reproducir todas las voces** y píldoras de aislamiento individual: **Solo Voz 1 (Aguda)**, **Solo Voz 2 (Media)**, **Solo Voz 3 (Grave)**.
* **Pentagrama Interactivo (`CustomPainter`):**
  * Pentagrama simple en Clave de Sol para 1 voz, y **Gran Pentagrama** (Sol + Fa unidos) automático para 2 y 3 voces.
  * Cada voz tiene su color pastel distintivo (Salvia, Ámbar, Lavanda). Al reproducir, una columna suave sigue el pulso activo.
* **Entrada de notas súper cómoda en móvil:**
  * Selector rápido entre **Teclado de piano deslizable** (con teclas amplias aptas para pulgar) y **Píldoras de grados de la tonalidad** (Do, Re, Mi...).

### Módulo 5: Entonación de Notas (Súper Visual con Micrófono)
Diseñado como una experiencia inmersiva, relajante y de altísima precisión visual:
* **Visualizador en Tiempo Real (elige o combina dos vistas suaves):**
  1. **Río de Entonación (*Pitch Ribbon*):** Un gráfico fluido que se desplaza de derecha a izquierda mostrando una franja horizontal iluminada como "zona afinada" (ej. $\pm 15$ cents) y la curva continua de tu voz en tiempo real.
  2. **Orbe Magnético de Afinación:** Un círculo central orgánico que flota hacia arriba si estás alto (*sharp*) o hacia abajo si estás bajo (*flat*). Al acercarte a la frecuencia objetivo, el orbe se alinea al centro, cambia suavemente a **verde salvia** y un anillo perimetral se llena durante $1.5\text{ segundos}$ hasta confirmar la nota con una micro-animación y pulso háptico.
* **Modos de práctica:**
  * *Nota aislada* (escucha la nota o léela en el pentagrama y cántala).
  * *Entonación de intervalos* (te da la tónica, te pide cantar una 3M, 5J, etc. ascendente o descendente).
  * *Rango vocal configurable* (Soprano, Contralto, Tenor, Barítono/Bajo) para que las notas siempre queden cómodas para la voz del usuario.

### Módulo 6: Entonación y Reconocimiento de Escalas
* **Toggle superior limpio:** **Reconocer (Oído)** vs **Entonar (Voz)**.
* **Catálogo de Escalas:** Mayor, Menor Natural, Menor Armónica, Menor Melódica, Modos Griegos (Dórico, Frigio, Lidio, Mixolidio), Pentatónica Mayor, Pentatónica Menor y Escala de Blues.
* **Visualización de Estructura:**
  * Mapa horizontal de nodos conectados representando cada grado de la escala y las distancias entre ellos (`T` = Tono, `S` = Semitono, `T+S` = 2da aumentada).
  * **En modo Reconocer:** Escuchas la escala (ascendente, descendente o ida y vuelta) y seleccionas cuál es; al responder, se iluminan los grados característicos que diferencian esa escala (ej. la 6ta mayor en Dórico o la 7ma sensible en Menor Armónica).
  * **En modo Entonar:** Los nodos de la escala se van activando uno a uno en pantalla junto con el feedback de altura del micrófono. A medida que entonas cada grado dentro de la tolerancia, el nodo florece en verde salvia y avanza al siguiente grado (con opción de modo libre o con pulso).

### Módulo 7: Intervalos y Enlaces de Acordes
* **Intervalos:** Ascendentes, descendentes, armónicos y mixtos, con filtro personalizable en Bottom Sheet, racha actual y mini-piano visual de feedback inmediato.
* **Enlaces de Acordes (4 voces):** Progresiones armónicas de 4 acordes en modo Mayor o Menor con algoritmo real de conducción de voces (*voice leading* mínimo movimiento). Permite escuchar la progresión completa o tocar cada tarjeta de acorde para oírlo aislado, y responder con píldoras de cifrado romano (`I`, `ii`, `IV`, `V`, `V7`, `vi`, `vii°`, etc.).

### Módulo 8: Desafíos entre Compañeros (Enviar y Resolver Dictados)
Flujo social simple, divertido y útil para estudiantes de conservatorio/música:
* **Crear y Enviar un Dictado:**
  * El usuario elige crear un **Dictado Rítmico** (binario o ternario) o un **Dictado Melódico** (1, 2 o 3 voces).
  * Puede **componerlo manualmente** en el mismo editor visual o generarlo automáticamente y ajustarlo.
  * Configura opcionalmente: título del desafío, mensaje para el compañero y si quiere poner un límite de escuchas (ej. "Máximo 5 reproducciones" o "Ilimitadas").
  * Al pulsar **"Enviar a un compañero"**, se genera una tarjeta compartible con **código corto (ej. `SOL-482`)** y **enlace directo** para mandar por WhatsApp, Telegram o AirDrop (`share_plus`).
* **Recibir y Resolver:**
  * El compañero toca el enlace (Deep Link) o ingresa el código en la pestaña **Desafíos**.
  * Resuelve el dictado en la misma interfaz limpia y visual.
  * Al terminar, ambos reciben una pantalla de **Resumen Comparativo** (precisión %, notas/figuras acertadas, cantidad de escuchas usadas) y un botón rápido de **"Devolver desafío"**.

### Módulo 9: Calendario de Práctica y Agenda de Estudio
* Estética de *habit tracker* cálido y motivador (sin presión punitiva).
* Vista mensual con puntos de color pastel por módulo practicado cada día, contador de racha y métricas mensuales (días activos, tiempo/ejercicios totales).
* Al tocar cualquier fecha, se despliega abajo el resumen de ese día y la **Agenda de Estudio** para agregar, tildar o borrar metas personalizadas (ej. "15 min de entonación de escalas menores") con opción de recordatorio local (`flutter_local_notifications`).

---

## 4. Plan de Implementación por Fases

Construye el proyecto de manera modular y limpia siguiendo esta estructura de carpetas (`lib/core`, `lib/features/{home,metronome,rhythm,melodic,intonation,scales,intervals,chords,challenges,calendar}`):

1. **Fase 1 — Design System y Esqueleto:** Configurar `ThemeData` cálido/orgánico, tipografía, paleta pastel, `FloatingPillNavBar`, componentes base (tarjetas redondeadas, bottom sheets, botones hápticos) y rutas en `go_router`.
2. **Fase 2 — Motores Core (Audio + Micrófono):** Implementar `AudioSynthService` (piano + percusión polifónica) y `PitchDetectorService` (captura de micrófono + algoritmo YIN en Isolate).
3. **Fase 3 — Metrónomo Espacial y Dictados Rítmicos:** Implementar `SpatialMetronomePainter` (2, 3 y 4 tiempos con subdivisión binaria/ternaria) y el módulo de dictados rítmicos con `6/8`, `9/8`, `12/8`.
4. **Fase 4 — Dictados Melódicos, Intervalos y Acordes:** Implementar `GrandStaffPainter` (1 a 3 voces), teclado táctil, intervalos y enlaces de acordes con *voice leading*.
5. **Fase 5 — Entonación Visual y Escalas:** Implementar el visualizador *Pitch Ribbon / Orbe Magnético* conectado al micrófono y el módulo dual (Oído / Voz) de escalas.
6. **Fase 6 — Desafíos entre Compañeros y Calendario:** Implementar serialización/compartido de dictados (Deep Links + código corto + backend) y el calendario con persistencia local y notificaciones.

Comienza proponiendo el árbol de archivos exacto y las dependencias en `pubspec.yaml`, y luego implementa la **Fase 1** completa con código listo para compilar.