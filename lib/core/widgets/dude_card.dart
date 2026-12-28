import 'package:material_ui/material_ui.dart';

import '../theme/app_spacing.dart';

/// Rounded surface used across Dude.
///
/// Supports either a solid [backgroundColor] or a rich [gradient].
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
    final isDark = theme.brightness == Brightness.dark;

    final effectiveColor = gradient == null
        ? (backgroundColor ?? theme.colorScheme.surface)
        : null;

    final content = Padding(padding: padding, child: child);

    Widget card = DecoratedBox(
      decoration: BoxDecoration(
        color: effectiveColor,
        gradient: gradient,
        borderRadius: borderRadius,
        border: borderColor == null
            ? null
            : Border.all(color: borderColor!, width: 1.5),
        boxShadow: isDark
            ? null
            : const [
                BoxShadow(
                  color: Color(0x0F1C1A36),
                  blurRadius: 18,
                  offset: Offset(0, 6),
                ),
              ],
      ),
      child: Material(
        type: MaterialType.transparency,
        child: onTap != null
            ? InkWell(
                onTap: onTap,
                borderRadius: borderRadius,
                splashColor: theme.colorScheme.primary.withValues(alpha: 0.08),
                highlightColor: theme.colorScheme.primary.withValues(
                  alpha: 0.04,
                ),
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
