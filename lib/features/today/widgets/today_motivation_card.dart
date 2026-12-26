import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/dude_card.dart';

/// Soft pastel gradient card highlighting a daily motivational note.
class TodayMotivationCard extends StatelessWidget {
  const TodayMotivationCard({
    super.key,
    required this.quote,
    required this.caption,
  });

  final String quote;
  final String caption;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dudeColors = DudeColors.of(context);

    return DudeCard(
      gradient: dudeColors.cardGradient,
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: theme.colorScheme.surface.withValues(alpha: 0.72),
              borderRadius: BorderRadius.circular(AppSpacing.radiusButton),
            ),
            child: Icon(
              Icons.auto_awesome_rounded,
              color: theme.colorScheme.primary,
              size: 20,
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  caption,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: dudeColors.secondaryText,
                  ),
                ),
                const SizedBox(height: AppSpacing.xxs),
                Text(
                  quote,
                  style: theme.textTheme.titleMedium,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
