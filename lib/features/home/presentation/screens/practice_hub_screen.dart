import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/ads/ad_banner_slot.dart';
import '../../../../core/domain/music_module.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/module_accent_badge.dart';
import '../../../../core/widgets/organic_card.dart';

class PracticeHubScreen extends StatelessWidget {
  const PracticeHubScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.md,
            AppSpacing.lg,
            120,
          ),
          children: [
            Text('Practicar', style: textTheme.headlineLarge),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Elige un módulo para entrenar sin distracciones.',
              style: textTheme.bodyMedium,
            ),
            const SizedBox(height: AppSpacing.md),
            ...MusicModule.practiceModules.map((module) {
              final pair = colors.forModule(module);
              return Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                child: OrganicCard(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: 12,
                  ),
                  onTap: () => context.push(module.routePath),
                  semanticLabel: module.title,
                  child: Row(
                    children: [
                      ModuleAccentBadge(module: module, size: 44, iconSize: 22),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Text(module.title, style: textTheme.titleMedium),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Icon(Icons.arrow_forward_rounded, color: pair.accent),
                    ],
                  ),
                ),
              );
            }),
            const SizedBox(height: AppSpacing.sm),
            const AdBannerSlot(),
          ],
        ),
      ),
    );
  }
}
