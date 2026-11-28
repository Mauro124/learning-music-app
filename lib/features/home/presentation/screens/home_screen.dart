import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_commander/flutter_commander.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/ads/ad_banner_slot.dart';
import '../../../../core/audio/pcm_wav_synth.dart';
import '../../../../core/domain/music_module.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/presentation/theme_commander.dart';
import '../../../../core/widgets/haptic_button.dart';
import '../../../../core/widgets/master_volume_slider.dart';
import '../../../../core/widgets/module_accent_badge.dart';
import '../../../../core/widgets/organic_bottom_sheet.dart';
import '../../../../core/widgets/organic_card.dart';
import '../../../calendar/presentation/commander/practice_commander.dart';
import '../../../challenges/domain/challenge_models.dart';
import '../../../challenges/presentation/commander/challenges_commander.dart';
import '../widgets/daily_goal_ring.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  bool _namePromptShown = false;

  String _greetingForHour(int hour) {
    if (hour < 12) return 'Buen día';
    if (hour < 20) return 'Buenas tardes';
    return 'Buenas noches';
  }

  void _maybePromptUserName(PracticeState storage) {
    if (_namePromptShown || !storage.hasLoadedPrefs) return;
    if (storage.userName != null && storage.userName!.trim().isNotEmpty) return;

    _namePromptShown = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      showDialog<void>(
        context: context,
        barrierDismissible: false,
        useRootNavigator: true,
        builder: (_) => const _WelcomeNameDialog(),
      );
    });
  }

  void _openAppearanceSheet(BuildContext context) {
    showOrganicBottomSheet<void>(
      context: context,
      title: 'Apariencia y Sonido',
      subtitle: 'Personaliza el ambiente visual, tu nombre y el timbre.',
      child: Builder(
        builder: (context) {
          final currentMode = context.select<ThemeCommander, ThemeMode>(
            (c) => c.state.themeMode,
          );
          final storage = context.select<PracticeCommander, PracticeState>(
            (c) => c.state,
          );
          final textTheme = Theme.of(context).textTheme;

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Tema', style: textTheme.titleMedium),
              const SizedBox(height: AppSpacing.sm),
              _ThemeOptionTile(
                label: 'Claro orgánico (Arena)',
                icon: Icons.wb_sunny_outlined,
                selected: currentMode == ThemeMode.light,
                onTap: () => context.dispatch<ThemeCommander>(
                  const SetThemeModeIntent(ThemeMode.light),
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              _ThemeOptionTile(
                label: 'Oscuro cálido (Carbón)',
                icon: Icons.nightlight_outlined,
                selected: currentMode == ThemeMode.dark,
                onTap: () => context.dispatch<ThemeCommander>(
                  const SetThemeModeIntent(ThemeMode.dark),
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              _ThemeOptionTile(
                label: 'Seguir sistema',
                icon: Icons.brightness_auto_outlined,
                selected: currentMode == ThemeMode.system,
                onTap: () => context.dispatch<ThemeCommander>(
                  const SetThemeModeIntent(ThemeMode.system),
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              Text('Sonido del instrumento', style: textTheme.titleMedium),
              const SizedBox(height: AppSpacing.sm),
              Wrap(
                spacing: AppSpacing.xs,
                runSpacing: AppSpacing.xs,
                children: InstrumentTimbre.values.map((t) {
                  return ChoiceChip(
                    label: Text(t.label),
                    selected: storage.instrumentTimbre == t,
                    onSelected: (_) => context.dispatch<PracticeCommander>(
                      SetInstrumentTimbreIntent(t),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: AppSpacing.lg),
              const MasterVolumeSlider(),
            ],
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final textTheme = Theme.of(context).textTheme;
    final greeting = _greetingForHour(DateTime.now().hour);

    final storage = context.select<PracticeCommander, PracticeState>(
      (c) => c.state,
    );
    _maybePromptUserName(storage);

    final displayName =
        (storage.userName != null && storage.userName!.trim().isNotEmpty)
        ? storage.userName!.trim()
        : 'Estudiante';
    final todayMinutes = storage.minutesForDate(DateTime.now());
    final challenges = context.select<ChallengesCommander, List<PeerChallenge>>(
      (c) => c.state.challenges,
    );
    final PeerChallenge? pendingChallenge = challenges.isEmpty
        ? null
        : (challenges.where((c) => !c.isCompleted).isNotEmpty
              ? challenges.firstWhere((c) => !c.isCompleted)
              : challenges.first);

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.md,
            AppSpacing.md,
            AppSpacing.md,
            120,
          ),
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    '$greeting, $displayName',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.headlineMedium,
                  ),
                ),
                Semantics(
                  button: true,
                  label: 'Apariencia y Sonido',
                  child: IconButton.filledTonal(
                    onPressed: () {
                      HapticFeedback.lightImpact();
                      _openAppearanceSheet(context);
                    },
                    style: IconButton.styleFrom(
                      backgroundColor: colors.surfaceMuted,
                      foregroundColor: colors.inkPrimary,
                    ),
                    icon: const Icon(Icons.palette_outlined),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            OrganicCard(
              child: DailyGoalRing(
                completedMinutes: todayMinutes,
                goalMinutes: storage.dailyGoalMinutes,
                streakDays: storage.streakDays,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            OrganicCard(
              backgroundColor: colors.melodic.surface,
              borderColor: colors.melodic.accent.withValues(alpha: 0.25),
              onTap: () => context.push(MusicModule.melodic.routePath),
              semanticLabel: 'Sesión sugerida: Dictado melódico a 2 voces',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: colors.surface,
                          borderRadius: BorderRadius.circular(AppRadius.pill),
                        ),
                        child: Text(
                          'SESIÓN SUGERIDA',
                          style: textTheme.labelMedium?.copyWith(
                            color: colors.melodic.accent,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.6,
                          ),
                        ),
                      ),
                      const Spacer(),
                      Text('8 min', style: textTheme.labelMedium),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Dictado melódico progresivo',
                    style: textTheme.titleLarge,
                  ),
                  const SizedBox(height: 12),
                  HapticButton(
                    label: 'Comenzar ahora',
                    icon: Icons.play_arrow_rounded,
                    accentColor: colors.melodic.accent,
                    onPressed: () =>
                        context.push(MusicModule.melodic.routePath),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Text('Entrenamiento libre', style: textTheme.titleLarge),
            const SizedBox(height: AppSpacing.sm),
            SizedBox(
              height: 118,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: MusicModule.practiceModules.length,
                separatorBuilder: (_, __) => const SizedBox(width: 12),
                itemBuilder: (context, index) {
                  final module = MusicModule.practiceModules[index];
                  final pair = colors.forModule(module);
                  return SizedBox(
                    width: 170,
                    child: OrganicCard(
                      padding: const EdgeInsets.all(12),
                      backgroundColor: pair.surface,
                      borderColor: pair.accent.withValues(alpha: 0.25),
                      onTap: () => context.push(module.routePath),
                      semanticLabel: module.title,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          ModuleAccentBadge(module: module),
                          const Spacer(),
                          Text(
                            module.title,
                            style: textTheme.titleMedium,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            '${module.estimatedMinutes} min',
                            style: textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            const AdBannerSlot(),
            if (pendingChallenge != null) ...[
              const SizedBox(height: AppSpacing.md),
              Text('Desafíos de compañeros', style: textTheme.titleLarge),
              const SizedBox(height: AppSpacing.sm),
              OrganicCard(
                backgroundColor: colors.challenges.surface,
                borderColor: colors.challenges.accent.withValues(alpha: 0.25),
                onTap: () =>
                    context.push('/challenge/${pendingChallenge.code}'),
                semanticLabel:
                    'Desafío de ${pendingChallenge.authorName}, código ${pendingChallenge.code}',
                child: Row(
                  children: [
                    const ModuleAccentBadge(module: MusicModule.challenges),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${pendingChallenge.authorName} te envió un dictado',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: textTheme.titleMedium,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${pendingChallenge.title} · Código ${pendingChallenge.code}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: textTheme.bodyMedium,
                          ),
                        ],
                      ),
                    ),
                    Icon(
                      Icons.arrow_forward_ios_rounded,
                      size: 16,
                      color: colors.challenges.accent,
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ThemeOptionTile extends StatelessWidget {
  const _ThemeOptionTile({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final textTheme = Theme.of(context).textTheme;

    return OrganicCard(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: 12,
      ),
      backgroundColor: selected ? colors.melodic.surface : colors.surfaceMuted,
      borderColor: selected ? colors.melodic.accent : colors.border,
      onTap: onTap,
      semanticLabel: label,
      child: Row(
        children: [
          Icon(
            icon,
            color: selected ? colors.melodic.accent : colors.inkSecondary,
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(child: Text(label, style: textTheme.titleMedium)),
          if (selected)
            Icon(Icons.check_circle_rounded, color: colors.melodic.accent),
        ],
      ),
    );
  }
}

class _WelcomeNameDialog extends StatefulWidget {
  const _WelcomeNameDialog();

  @override
  State<_WelcomeNameDialog> createState() => _WelcomeNameDialogState();
}

class _WelcomeNameDialogState extends State<_WelcomeNameDialog> {
  final TextEditingController _ctrl = TextEditingController();

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      title: const Text('¡Te damos la bienvenida!'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('¿Cómo te llamas? Lo guardamos en tu teléfono.'),
          const SizedBox(height: AppSpacing.md),
          TextField(
            controller: _ctrl,
            autofocus: true,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(
              hintText: 'Tu nombre',
              border: OutlineInputBorder(),
            ),
          ),
        ],
      ),
      actions: [
        HapticButton(
          label: 'Comenzar',
          onPressed: () {
            final text = _ctrl.text.trim();
            if (text.isEmpty) return;
            context.dispatch<PracticeCommander>(SetUserNameIntent(text));
            Navigator.of(context).pop();
          },
        ),
      ],
    );
  }
}
