import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import 'dude_button.dart';
import 'dude_card.dart';
import 'dude_empty_state.dart';
import 'dude_gradient_background.dart';

/// Shared placeholder scaffold for features scheduled in later phases.
///
/// Keeps every upcoming screen visually consistent with Dude's Pastel
/// Minimalist theme while supporting light/dark modes and clean navigation
/// back to the main sections.
class DudePlaceholderScreen extends StatelessWidget {
  const DudePlaceholderScreen({
    super.key,
    required this.title,
    required this.heading,
    required this.description,
    required this.icon,
    this.phaseLabel,
    this.badgeColor,
    this.backButtonLabel,
    this.onBackPressed,
    this.showAppBarBackButton = false,
  });

  final String title;
  final String heading;
  final String description;
  final IconData icon;
  final String? phaseLabel;
  final Color? badgeColor;
  final String? backButtonLabel;
  final VoidCallback? onBackPressed;
  final bool showAppBarBackButton;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dudeColors = DudeColors.of(context);

    return DudeGradientBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          title: Text(title),
          leading: showAppBarBackButton
              ? IconButton(
                  icon: const Icon(Icons.arrow_back_rounded),
                  tooltip: 'Back',
                  onPressed: onBackPressed,
                )
              : null,
        ),
        body: SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: AppSpacing.screenPadding,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (phaseLabel != null) ...[
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.sm,
                        vertical: AppSpacing.xxs,
                      ),
                      decoration: BoxDecoration(
                        color: theme.brightness == Brightness.light
                            ? dudeColors.lavender
                            : dudeColors.lavender.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(
                          AppSpacing.radiusPill,
                        ),
                      ),
                      child: Text(
                        phaseLabel!,
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: theme.colorScheme.onSurface,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                ],
                DudeCard(
                  padding: EdgeInsets.zero,
                  child: DudeEmptyState(
                    icon: icon,
                    badgeColor: badgeColor,
                    title: heading,
                    description: description,
                    action: backButtonLabel != null && onBackPressed != null
                        ? DudeButton(
                            label: backButtonLabel!,
                            variant: DudeButtonVariant.secondary,
                            icon: Icons.arrow_back_rounded,
                            onPressed: onBackPressed,
                          )
                        : null,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
