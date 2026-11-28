import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../ads/ad_banner_slot.dart';
import '../domain/music_module.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import 'master_volume_slider.dart';
import 'module_accent_badge.dart';
import 'organic_bottom_sheet.dart';

/// Plantilla minimalista con Progressive Disclosure:
/// 1 acción principal centrada y ajustes agrupados en Modal Bottom Sheet.
class PracticeScaffold extends StatelessWidget {
  const PracticeScaffold({
    super.key,
    required this.module,
    required this.body,
    this.settingsTitle = 'Ajustes del ejercicio',
    this.settingsSubtitle,
    this.settingsBuilder,
    this.bottomAction,
    this.showBanner = true,
  });

  final MusicModule module;
  final Widget body;
  final String settingsTitle;
  final String? settingsSubtitle;
  final WidgetBuilder? settingsBuilder;
  final Widget? bottomAction;
  final bool showBanner;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.md,
                AppSpacing.sm,
                AppSpacing.md,
                AppSpacing.sm,
              ),
              child: Row(
                children: [
                  Semantics(
                    button: true,
                    label: 'Volver',
                    child: IconButton.filledTonal(
                      onPressed: () {
                        HapticFeedback.lightImpact();
                        if (context.canPop()) {
                          context.pop();
                        } else {
                          context.go('/practice');
                        }
                      },
                      style: IconButton.styleFrom(
                        backgroundColor: colors.surfaceMuted,
                        foregroundColor: colors.inkPrimary,
                      ),
                      icon: const Icon(Icons.arrow_back_rounded),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  ModuleAccentBadge(module: module, size: 40, iconSize: 20),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      module.title,
                      style: textTheme.titleLarge,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (settingsBuilder != null)
                    Semantics(
                      button: true,
                      label: 'Ajustes',
                      child: TextButton.icon(
                        onPressed: () {
                          HapticFeedback.lightImpact();
                          showOrganicBottomSheet<void>(
                            context: context,
                            title: settingsTitle,
                            subtitle: settingsSubtitle,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Builder(builder: settingsBuilder!),
                                const SizedBox(height: AppSpacing.md),
                                const Divider(),
                                const SizedBox(height: AppSpacing.md),
                                const MasterVolumeSlider(),
                              ],
                            ),
                          );
                        },
                        style: TextButton.styleFrom(
                          backgroundColor: colors.surfaceMuted,
                          foregroundColor: colors.inkPrimary,
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.md,
                            vertical: AppSpacing.sm,
                          ),
                          shape: const StadiumBorder(),
                        ),
                        icon: const Icon(Icons.tune_rounded, size: 18),
                        label: const Text('Ajustes'),
                      ),
                    ),
                ],
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
                child: body,
              ),
            ),
            if (showBanner)
              const Padding(
                padding: EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  AppSpacing.xs,
                  AppSpacing.lg,
                  0,
                ),
                child: AdBannerSlot(),
              ),
            if (bottomAction != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  AppSpacing.sm,
                  AppSpacing.lg,
                  AppSpacing.lg,
                ),
                child: bottomAction!,
              ),
          ],
        ),
      ),
    );
  }
}
