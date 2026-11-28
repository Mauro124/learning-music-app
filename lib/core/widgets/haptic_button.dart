import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';

enum HapticIntensity { light, medium }

enum HapticButtonVariant { primary, tonal, ghost }

class HapticButton extends StatelessWidget {
  const HapticButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.accentColor,
    this.tintColor,
    this.variant = HapticButtonVariant.primary,
    this.haptic = HapticIntensity.light,
    this.expanded = false,
    this.compact = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final Color? accentColor;
  final Color? tintColor;
  final HapticButtonVariant variant;
  final HapticIntensity haptic;
  final bool expanded;
  final bool compact;

  void _triggerHaptic() {
    switch (haptic) {
      case HapticIntensity.light:
        HapticFeedback.lightImpact();
      case HapticIntensity.medium:
        HapticFeedback.mediumImpact();
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final resolvedAccent = accentColor ?? Theme.of(context).colorScheme.primary;
    final resolvedTint = tintColor ?? colors.surfaceMuted;

    final (Color bg, Color fg, BorderSide side) = switch (variant) {
      HapticButtonVariant.primary => (
        resolvedAccent,
        Colors.white,
        BorderSide.none,
      ),
      HapticButtonVariant.tonal => (
        resolvedTint,
        colors.inkPrimary,
        BorderSide(color: colors.border),
      ),
      HapticButtonVariant.ghost => (
        Colors.transparent,
        colors.inkPrimary,
        BorderSide(color: colors.border),
      ),
    };

    final button = FilledButton(
      onPressed: onPressed == null
          ? null
          : () {
              _triggerHaptic();
              onPressed!();
            },
      style: FilledButton.styleFrom(
        backgroundColor: bg,
        foregroundColor: fg,
        elevation: 0,
        side: side,
        minimumSize: Size(expanded ? double.infinity : 0, compact ? 42 : 52),
        padding: compact
            ? const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: 10,
              )
            : const EdgeInsets.symmetric(
                horizontal: AppSpacing.lg,
                vertical: AppSpacing.md,
              ),
        shape: const StadiumBorder(),
      ),
      child: Row(
        mainAxisSize: expanded ? MainAxisSize.max : MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (icon != null) ...[
            Icon(icon, size: compact ? 18 : 20),
            const SizedBox(width: AppSpacing.sm),
          ],
          Flexible(child: Text(label, overflow: TextOverflow.ellipsis)),
        ],
      ),
    );

    return Semantics(button: true, label: label, child: button);
  }
}
