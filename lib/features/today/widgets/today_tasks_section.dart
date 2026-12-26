import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/dude_card.dart';
import '../../../core/widgets/dude_section_header.dart';
import '../data/today_sample_data.dart';

/// Lists sample upcoming tasks and deadlines with a link to Tasks.
class TodayTasksSection extends StatelessWidget {
  const TodayTasksSection({
    super.key,
    required this.items,
    required this.onViewAll,
  });

  final List<SampleTaskItem> items;
  final VoidCallback onViewAll;

  Color _badgeColor(
    ThemeData theme,
    DudeColors dudeColors,
    SamplePastelAccent accent,
  ) {
    final base = switch (accent) {
      SamplePastelAccent.lavender => dudeColors.lavender,
      SamplePastelAccent.mint => dudeColors.mint,
      SamplePastelAccent.skyBlue => dudeColors.skyBlue,
      SamplePastelAccent.peach => dudeColors.peach,
    };
    return theme.brightness == Brightness.light
        ? base
        : base.withValues(alpha: 0.2);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dudeColors = DudeColors.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DudeSectionHeader(
          title: 'Upcoming Tasks',
          actionText: 'View all',
          onAction: onViewAll,
        ),
        const SizedBox(height: AppSpacing.xs),
        for (var i = 0; i < items.length; i++) ...[
          DudeCard(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.sm,
            ),
            child: Row(
              children: [
                Icon(
                  Icons.radio_button_unchecked_rounded,
                  size: 20,
                  color: dudeColors.secondaryText,
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        items[i].title,
                        style: theme.textTheme.titleSmall,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: AppSpacing.xxs),
                      Text(
                        items[i].dueLabel,
                        style: theme.textTheme.bodySmall,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.xs),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.xs,
                    vertical: AppSpacing.xxs,
                  ),
                  decoration: BoxDecoration(
                    color: _badgeColor(theme, dudeColors, items[i].accent),
                    borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
                  ),
                  child: Text(
                    items[i].tag,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: theme.colorScheme.onSurface,
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (i < items.length - 1) const SizedBox(height: AppSpacing.xs),
        ],
      ],
    );
  }
}
