import 'package:flutter/material.dart';

import '../theme/app_spacing.dart';
import 'haptic_button.dart';

/// Barra reutilizable y consistente para acciones de edición (`Deshacer` / `Limpiar`).
class EditActionBar extends StatelessWidget {
  const EditActionBar({
    super.key,
    required this.onUndo,
    required this.onClear,
    this.undoLabel = 'Deshacer',
    this.clearLabel = 'Limpiar',
  });

  final VoidCallback? onUndo;
  final VoidCallback? onClear;
  final String undoLabel;
  final String clearLabel;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: HapticButton(
            label: undoLabel,
            icon: Icons.undo_rounded,
            variant: HapticButtonVariant.ghost,
            compact: true,
            expanded: true,
            onPressed: onUndo,
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: HapticButton(
            label: clearLabel,
            icon: Icons.delete_outline_rounded,
            variant: HapticButtonVariant.ghost,
            compact: true,
            expanded: true,
            onPressed: onClear,
          ),
        ),
      ],
    );
  }
}
