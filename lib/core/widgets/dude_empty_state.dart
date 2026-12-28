import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import 'dude_mascot.dart';

/// Friendly placeholder shown when a list or section has no content yet.
///
/// Dude holds up an [icon] badge (or a custom [illustration] is shown) above a
/// clear [title], short [description], and optional follow-up [action].
class DudeEmptyState extends StatelessWidget {
  const DudeEmptyState({
    super.key,
    required this.title,
    required this.description,
    this.icon = Icons.inbox_rounded,
    this.illustration,
    this.badgeColor,
    this.look = MascotLook.cheerful,
    this.action,
  });

  final String title;
  final String description;
  final IconData icon;
  final Widget? illustration;
  final Color? badgeColor;
  final MascotLook look;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dudeColors = DudeColors.of(context);
    final effectiveBadgeColor =
        badgeColor ??
        (theme.brightness == Brightness.light
            ? dudeColors.lavender
            : theme.colorScheme.primaryContainer);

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
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    DudeMascot(look: look, size: 116),
                    Positioned(
                      right: -14,
                      bottom: 4,
                      child: Transform.rotate(
                        angle: 0.12,
                        child: Container(
                          width: 46,
                          height: 46,
                          decoration: BoxDecoration(
                            color: effectiveBadgeColor,
                            borderRadius: BorderRadius.circular(15),
                            border: Border.all(
                              color: theme.colorScheme.surface,
                              width: 3,
                            ),
                          ),
                          child: Icon(
                            icon,
                            size: 22,
                            color: theme.colorScheme.onSurface,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
            const SizedBox(height: AppSpacing.md),
            Text(
              title,
              textAlign: TextAlign.center,
              style: theme.textTheme.headlineSmall,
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
