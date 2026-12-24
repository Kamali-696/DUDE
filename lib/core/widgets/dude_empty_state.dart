import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';

/// Friendly placeholder shown when a list or section has no content yet.
///
/// Pairs a soft pastel icon badge (or custom [illustration]) with a clear
/// [title], short [description], and optional follow-up [action].
class DudeEmptyState extends StatelessWidget {
  const DudeEmptyState({
    super.key,
    required this.title,
    required this.description,
    this.icon = Icons.inbox_rounded,
    this.illustration,
    this.badgeColor,
    this.action,
  });

  final String title;
  final String description;
  final IconData icon;
  final Widget? illustration;
  final Color? badgeColor;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dudeColors = DudeColors.of(context);
    final effectiveBadgeColor =
        badgeColor ??
        (theme.brightness == Brightness.light
            ? dudeColors.lavender
            : dudeColors.lavender.withValues(alpha: 0.2));

    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.xl,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            illustration ??
                Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                    color: effectiveBadgeColor,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    icon,
                    size: 30,
                    color: theme.colorScheme.primary,
                  ),
                ),
            const SizedBox(height: AppSpacing.md),
            Text(
              title,
              textAlign: TextAlign.center,
              style: theme.textTheme.titleMedium,
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              description,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: dudeColors.secondaryText,
              ),
            ),
            if (action != null) ...[
              const SizedBox(height: AppSpacing.md),
              action!,
            ],
          ],
        ),
      ),
    );
  }
}
