import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';

/// Rounded minimalist card used across Dude.
///
/// Uses a clean 16dp border radius and a delicate border instead of heavy
/// shadows. Supports either a solid [backgroundColor] or a soft [gradient],
/// plus an optional [onTap] ripple handler.
class DudeCard extends StatelessWidget {
  const DudeCard({
    super.key,
    required this.child,
    this.padding = AppSpacing.cardPadding,
    this.margin,
    this.backgroundColor,
    this.gradient,
    this.borderColor,
    this.borderRadius = AppSpacing.cardBorderRadius,
    this.onTap,
    this.semanticLabel,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry? margin;
  final Color? backgroundColor;
  final Gradient? gradient;
  final Color? borderColor;
  final BorderRadius borderRadius;
  final VoidCallback? onTap;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dudeColors = DudeColors.of(context);
    final effectiveColor = gradient == null
        ? (backgroundColor ?? theme.colorScheme.surface)
        : null;
    final effectiveBorderColor = borderColor ?? dudeColors.border;

    final content = Padding(padding: padding, child: child);

    Widget card = DecoratedBox(
      decoration: BoxDecoration(
        color: effectiveColor,
        gradient: gradient,
        borderRadius: borderRadius,
        border: Border.all(color: effectiveBorderColor, width: 1),
        boxShadow: theme.brightness == Brightness.light
            ? [
                BoxShadow(
                  color: const Color(0xFF26334A).withValues(alpha: 0.04),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ]
            : null,
      ),
      child: Material(
        type: MaterialType.transparency,
        child: onTap != null
            ? InkWell(
                onTap: onTap,
                borderRadius: borderRadius,
                child: content,
              )
            : content,
      ),
    );

    if (margin != null) {
      card = Padding(padding: margin!, child: card);
    }

    if (semanticLabel != null) {
      card = Semantics(
        label: semanticLabel,
        button: onTap != null,
        child: card,
      );
    }

    return card;
  }
}
