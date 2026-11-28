import 'dart:async';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:permission_handler/permission_handler.dart';
import 'package:record/record.dart';

import '../music/music_theory.dart';
import 'yin_pitch_detector.dart';

/// Captura PCM16 a 44.1 kHz, ejecuta YIN en Isolate y aplica filtro anti-vibrato.
class PitchDetectorService {
  static const int sampleRate = 44100;
  static const int windowSize = 2048;

  final AudioRecorder _recorder = AudioRecorder();
  final StreamController<PitchReading> _controller =
      StreamController<PitchReading>.broadcast();
  final StreamController<bool> _runningController =
      StreamController<bool>.broadcast();

  StreamSubscription<Uint8List>? _audioSub;
  Isolate? _workerIsolate;
  SendPort? _workerSendPort;
  ReceivePort? _mainReceivePort;
  final List<double> _sampleBuffer = <double>[];

  // Filtro anti-vibrato: mediana de ventana + EMA + onset gate
  final List<double> _recentHz = <double>[];
  double? _emaHz;
  int _consecutiveVoiced = 0;

  bool _isRunning = false;
  bool _isTransitioning = false;
  DateTime _lastEmitAt = DateTime.fromMillisecondsSinceEpoch(0);

  Stream<PitchReading> get readings => _controller.stream;
  Stream<bool> get runningState => _runningController.stream;
  bool get isRunning => _isRunning;

  void _emitRunning(bool running) {
    _isRunning = running;
    if (!_runningController.isClosed) {
      _runningController.add(running);
    }
  }

  Future<bool> start() async {
    if (_isRunning) return true;
    if (_isTransitioning) return false;
    _isTransitioning = true;

    try {
      final status = await Permission.microphone.request();
      if (!status.isGranted) {
        _emitRunning(false);
        return false;
      }

      final hasPermission = await _recorder.hasPermission();
      if (!hasPermission) {
        _emitRunning(false);
        return false;
      }

      if (await _recorder.isRecording()) {
        await _recorder.stop();
      }

      await _spawnWorker();

      final stream = await _recorder.startStream(
        const RecordConfig(
          encoder: AudioEncoder.pcm16bits,
          sampleRate: sampleRate,
          numChannels: 1,
        ),
      );

      _sampleBuffer.clear();
      _resetSmoother();
      _emitRunning(true);

      _audioSub = stream.listen(
        (bytes) {
          final byteData = ByteData.sublistView(bytes);
          for (var i = 0; i + 1 < bytes.length; i += 2) {
            final pcm = byteData.getInt16(i, Endian.little);
            _sampleBuffer.add(pcm / 32768.0);
          }

          while (_sampleBuffer.length >= windowSize) {
            final window = Float64List.fromList(
              _sampleBuffer.sublist(0, windowSize),
            );
            _sampleBuffer.removeRange(0, windowSize ~/ 2);
            _workerSendPort?.send(window);
          }
        },
        onError: (_) {
          _cleanupResources();
        },
        onDone: () {
          _cleanupResources();
        },
      );

      return true;
    } catch (_) {
      await _cleanupResources();
      return false;
    } finally {
      _isTransitioning = false;
    }
  }

  void _resetSmoother() {
    _recentHz.clear();
    _emaHz = null;
    _consecutiveVoiced = 0;
  }

  PitchReading _smoothReading(PitchReading raw) {
    if (!raw.isVoiced || raw.rms < 0.012) {
      _consecutiveVoiced = 0;
      _recentHz.clear();
      _emaHz = null;
      return PitchReading.silent;
    }

    _consecutiveVoiced++;
    _recentHz.add(raw.frequencyHz);
    if (_recentHz.length > 5) {
      _recentHz.removeAt(0);
    }

    // Onset gate: 3 frames consecutivos para evitar transientes iniciales
    if (_consecutiveVoiced < 3) {
      return PitchReading.silent;
    }

    final sorted = [..._recentHz]..sort();
    final medianHz = sorted[sorted.length ~/ 2];

    if (_emaHz == null || (medianHz - _emaHz!).abs() / _emaHz! > 0.12) {
      _emaHz = medianHz;
    } else {
      _emaHz = _emaHz! * 0.72 + medianHz * 0.28;
    }

    final smoothHz = _emaHz!;
    final midiDouble = MusicTheory.frequencyToMidiDouble(smoothHz);
    final nearestMidi = midiDouble.round();
    final cents = (midiDouble - nearestMidi) * 100.0;

    return PitchReading(
      frequencyHz: smoothHz,
      midiNote: nearestMidi,
      noteName: MusicTheory.midiToNoteName(nearestMidi),
      centsOffset: cents,
      rms: raw.rms,
      isVoiced: true,
    );
  }

  Future<void> _spawnWorker() async {
    final readyCompleter = Completer<SendPort>();
    _mainReceivePort = ReceivePort();
    _mainReceivePort!.listen((message) {
      if (message is SendPort) {
        if (!readyCompleter.isCompleted) {
          readyCompleter.complete(message);
        }
      } else if (message is PitchReading && !_controller.isClosed) {
        final smoothed = _smoothReading(message);
        final now = DateTime.now();
        if (now.difference(_lastEmitAt).inMilliseconds >= 45) {
          _lastEmitAt = now;
          _controller.add(smoothed);
        }
      }
    });

    _workerIsolate = await Isolate.spawn(
      _yinIsolateEntry,
      _mainReceivePort!.sendPort,
    );
    _workerSendPort = await readyCompleter.future;
  }

  static void _yinIsolateEntry(SendPort replyPort) {
    final inbox = ReceivePort();
    replyPort.send(inbox.sendPort);

    inbox.listen((message) {
      if (message is Float64List) {
        final reading = YinPitchDetector.detect(
          message,
          sampleRate: sampleRate,
        );
        replyPort.send(reading);
      }
    });
  }

  Future<void> _cleanupResources() async {
    _emitRunning(false);
    await _audioSub?.cancel();
    _audioSub = null;
    try {
      if (await _recorder.isRecording()) {
        await _recorder.stop();
      }
    } catch (_) {}
    _workerIsolate?.kill(priority: Isolate.immediate);
    _workerIsolate = null;
    _workerSendPort = null;
    _mainReceivePort?.close();
    _mainReceivePort = null;
    _sampleBuffer.clear();
    _resetSmoother();
    if (!_controller.isClosed) {
      _controller.add(PitchReading.silent);
    }
  }

  Future<void> stop() async {
    if (_isTransitioning) return;
    _isTransitioning = true;
    try {
      await _cleanupResources();
    } finally {
      _isTransitioning = false;
    }
  }

  Future<void> dispose() async {
    await stop();
    await _recorder.dispose();
    await _controller.close();
    await _runningController.close();
  }
}
