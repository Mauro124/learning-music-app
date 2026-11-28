import 'package:flutter/material.dart';
import 'package:flutter_commander/flutter_commander.dart';
import 'package:go_router/go_router.dart';

import 'core/di/app_services.dart';
import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/data/repositories/shared_prefs_theme_repository.dart';
import 'core/theme/presentation/theme_commander.dart';
import 'features/calendar/data/repositories/shared_prefs_practice_repository.dart';
import 'features/calendar/presentation/commander/practice_commander.dart';
import 'features/challenges/data/repositories/shared_prefs_challenges_repository.dart';
import 'features/challenges/presentation/commander/challenges_commander.dart';

class AudioperspectivaApp extends StatefulWidget {
  const AudioperspectivaApp({super.key});

  @override
  State<AudioperspectivaApp> createState() => _AudioperspectivaAppState();
}

class _AudioperspectivaAppState extends State<AudioperspectivaApp> {
  late final AppServices _services;
  late final GoRouter _router;

  @override
  void initState() {
    super.initState();
    _services = AppServices();
    _router = createAppRouter();
    Future.microtask(() {
      if (mounted) {
        _services.adService.initialize();
      }
    });
  }

  @override
  void dispose() {
    _router.dispose();
    _services.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppServicesScope(
      services: _services,
      child: CommanderScope<ThemeCommander>(
        create: (_) =>
            ThemeCommander(repository: SharedPrefsThemeRepository())
              ..dispatch(const LoadThemeIntent()),
        child: CommanderScope<PracticeCommander>(
          create: (_) => PracticeCommander(
            repository: SharedPrefsPracticeRepository(
              notificationService: _services.notifications,
            ),
            audioSynth: _services.audioSynth,
          )..dispatch(const LoadPracticeIntent()),
          child: CommanderScope<ChallengesCommander>(
            create: (_) => ChallengesCommander(
              repository: SharedPrefsChallengesRepository(),
            )..dispatch(const LoadChallengesIntent()),
            child: Builder(
              builder: (context) {
                final themeMode = context.select<ThemeCommander, ThemeMode>(
                  (c) => c.state.themeMode,
                );
                return MaterialApp.router(
                  title: 'Learning Music App',
                  debugShowCheckedModeBanner: false,
                  theme: AppTheme.light(),
                  darkTheme: AppTheme.dark(),
                  themeMode: themeMode,
                  routerConfig: _router,
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
