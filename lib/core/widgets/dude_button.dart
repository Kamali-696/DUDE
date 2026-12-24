import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';

/// Visual style options for [DudeButton].
enum DudeButtonVariant {
  /// High-emphasis filled button using the accent color.
  primary,

  /// Low-emphasis tinted/bordered button for secondary actions.
  secondary,
}

/// Reusable rounded button with consistent height, padding, and states.
///
/// Passing `null` to [onPressed] automatically puts the button into its
/// accessible disabled state.
class DudeButton extends StatelessWidget {
  const DudeButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.variant = DudeButtonVariant.primary,
    this.icon,
    this.isFullWidth = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final DudeButtonVariant variant;
  final IconData? icon;
  final bool isFullWidth;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dudeColors = DudeColors.of(context);
    final labelWidget = Text(label);

    final Widget button = switch (variant) {
      DudeButtonVariant.primary =>
        icon != null
            ? ElevatedButton.icon(
                onPressed: onPressed,
                icon: Icon(icon, size: 18),
                label: labelWidget,
              )
            : ElevatedButton(onPressed: onPressed, child: labelWidget),
      DudeButtonVariant.secondary => _buildSecondaryButton(
        theme: theme,
        dudeColors: dudeColors,
        labelWidget: labelWidget,
      ),
    };

    if (isFullWidth) {
      return SizedBox(width: double.infinity, child: button);
    }
    return button;
  }

  Widget _buildSecondaryButton({
    required ThemeData theme,
    required DudeColors dudeColors,
    required Widget labelWidget,
  }) {
    final style = OutlinedButton.styleFrom(
      backgroundColor: theme.brightness == Brightness.light
          ? dudeColors.lavender.withValues(alpha: 0.45)
          : theme.colorScheme.surface,
      foregroundColor: theme.colorScheme.onSurface,
      disabledBackgroundColor: dudeColors.border.withValues(alpha: 0.35),
      disabledForegroundColor: dudeColors.secondaryText,
      minimumSize: const Size(0, AppSpacing.buttonHeight),
      padding: AppSpacing.buttonPadding,
      side: BorderSide(color: dudeColors.border, width: 1.2),
      shape: const RoundedRectangleBorder(
        borderRadius: AppSpacing.buttonBorderRadius,
      ),
    );

    return icon != null
        ? OutlinedButton.icon(
            onPressed: onPressed,
            style: style,
            icon: Icon(icon, size: 18),
            label: labelWidget,
          )
        : OutlinedButton(
            onPressed: onPressed,
            style: style,
            child: labelWidget,
          );
  }
}
