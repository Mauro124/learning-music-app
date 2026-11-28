import 'package:flutter/widgets.dart';

import '../ads/ad_service.dart';
import '../audio/audio_synth_service.dart';
import '../audio/pitch_detector_service.dart';
import '../notifications/notification_service.dart';

/// Contenedor centralizado de servicios de hardware, audio, notificaciones y ads.
class AppServices {
  AppServices({
    AudioSynthService? audioSynth,
    PitchDetectorService? pitchDetector,
    NotificationService? notifications,
    AdService? adService,
  }) : audioSynth = audioSynth ?? AudioSynthService(),
       pitchDetector = pitchDetector ?? PitchDetectorService(),
       notifications = notifications ?? NotificationService(),
       adService = adService ?? AdService();

  final AudioSynthService audioSynth;
  final PitchDetectorService pitchDetector;
  final NotificationService notifications;
  final AdService adService;

  Future<void> dispose() async {
    adService.dispose();
    await audioSynth.dispose();
    await pitchDetector.dispose();
  }
}

/// Provee [AppServices] en el árbol de widgets sin acoplar a Riverpod.
class AppServicesScope extends InheritedWidget {
  const AppServicesScope({
    super.key,
    required this.services,
    required super.child,
  });

  final AppServices services;

  static AppServices of(BuildContext context) {
    final scope =
        context
                .getElementForInheritedWidgetOfExactType<AppServicesScope>()
                ?.widget
            as AppServicesScope?;
    assert(scope != null, 'AppServicesScope not found in widget tree.');
    return scope!.services;
  }

  @override
  bool updateShouldNotify(AppServicesScope oldWidget) {
    return !identical(oldWidget.services, services);
  }
}

extension AppServicesContextX on BuildContext {
  AppServices get services => AppServicesScope.of(this);
}
