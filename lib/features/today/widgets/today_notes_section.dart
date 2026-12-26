import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/dude_card.dart';
import '../../../core/widgets/dude_section_header.dart';
import '../data/today_sample_data.dart';

/// Shows quick placeholder notes with a link to the Notes destination.
class TodayNotesSection extends StatelessWidget {
  const TodayNotesSection({
    super.key,
    required this.items,
    required this.onViewAll,
  });

  final List<SampleNoteItem> items;
  final VoidCallback onViewAll;

  Color _cardColor(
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
        ? base.withValues(alpha: 0.55)
        : base.withValues(alpha: 0.14);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dudeColors = DudeColors.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DudeSectionHeader(
          title: 'Quick Notes',
          actionText: 'View all',
          onAction: onViewAll,
        ),
        const SizedBox(height: AppSpacing.xs),
        for (var i = 0; i < items.length; i++) ...[
          DudeCard(
            backgroundColor: _cardColor(theme, dudeColors, items[i].accent),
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
                  items[i].preview,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: dudeColors.secondaryText,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  items[i].updatedLabel,
                  style: theme.textTheme.labelSmall,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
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
