import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../di/app_services.dart';

import '../../features/calendar/presentation/screens/calendar_screen.dart';
import '../../features/challenges/presentation/screens/challenge_detail_screen.dart';
import '../../features/challenges/presentation/screens/challenges_screen.dart';
import '../../features/chords/presentation/screens/chords_screen.dart';
import '../../features/home/presentation/screens/home_screen.dart';
import '../../features/home/presentation/screens/practice_hub_screen.dart';
import '../../features/intervals/presentation/screens/intervals_screen.dart';
import '../../features/intonation/presentation/screens/intonation_screen.dart';
import '../../features/melodic/presentation/screens/melodic_screen.dart';
import '../../features/metronome/presentation/screens/metronome_screen.dart';
import '../../features/rhythm/presentation/screens/rhythm_screen.dart';
import '../../features/scales/presentation/screens/scales_screen.dart';
import '../../features/splash/presentation/screens/splash_screen.dart';
import '../widgets/floating_pill_nav_bar.dart';

final GlobalKey<NavigatorState> rootNavigatorKey = GlobalKey<NavigatorState>(
  debugLabel: 'root',
);

GoRouter createAppRouter() {
  return GoRouter(
    navigatorKey: rootNavigatorKey,
    initialLocation: '/splash',
    routes: [
      GoRoute(
        path: '/splash',
        builder: (context, state) => const SplashScreen(),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return AppShellScaffold(navigationShell: navigationShell);
        },
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/home',
                builder: (context, state) => const HomeScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/practice',
                builder: (context, state) => const PracticeHubScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/challenges',
                builder: (context, state) => const ChallengesScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/calendar',
                builder: (context, state) => const CalendarScreen(),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        parentNavigatorKey: rootNavigatorKey,
        path: '/practice/metronome',
        builder: (context, state) => const MetronomeScreen(),
      ),
      GoRoute(
        parentNavigatorKey: rootNavigatorKey,
        path: '/practice/rhythm',
        builder: (context, state) => const RhythmScreen(),
      ),
      GoRoute(
        parentNavigatorKey: rootNavigatorKey,
        path: '/practice/melodic',
        builder: (context, state) => const MelodicScreen(),
      ),
      GoRoute(
        parentNavigatorKey: rootNavigatorKey,
        path: '/practice/intonation',
        builder: (context, state) => const IntonationScreen(),
      ),
      GoRoute(
        parentNavigatorKey: rootNavigatorKey,
        path: '/practice/scales',
        builder: (context, state) => const ScalesScreen(),
      ),
      GoRoute(
        parentNavigatorKey: rootNavigatorKey,
        path: '/practice/intervals',
        builder: (context, state) => const IntervalsScreen(),
      ),
      GoRoute(
        parentNavigatorKey: rootNavigatorKey,
        path: '/practice/chords',
        builder: (context, state) => const ChordsScreen(),
      ),
      GoRoute(
        parentNavigatorKey: rootNavigatorKey,
        path: '/challenge/:code',
        builder: (context, state) => ChallengeDetailScreen(
          code: state.pathParameters['code'] ?? 'SOL-482',
        ),
      ),
    ],
  );
}

class AppShellScaffold extends StatelessWidget {
  const AppShellScaffold({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        if (navigationShell.currentIndex != 0) {
          navigationShell.goBranch(0);
          return;
        }
        context.services.adService.showExitInterstitialOnce(
          onComplete: () {
            SystemNavigator.pop();
          },
        );
      },
      child: Scaffold(
        extendBody: true,
        body: navigationShell,
        bottomNavigationBar: FloatingPillNavBar(
          currentIndex: navigationShell.currentIndex,
          onSelect: (index) {
            navigationShell.goBranch(
              index,
              initialLocation: index == navigationShell.currentIndex,
            );
          },
        ),
      ),
    );
  }
}
