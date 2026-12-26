import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/dude_card.dart';
import '../../../core/widgets/dude_section_header.dart';
import '../data/today_sample_data.dart';

/// Displays placeholder attendance percentages with a link to Attendance.
class TodayAttendanceSection extends StatelessWidget {
  const TodayAttendanceSection({
    super.key,
    required this.items,
    required this.onViewAll,
  });

  final List<SampleAttendanceItem> items;
  final VoidCallback onViewAll;

  Color _barColor(DudeColors dudeColors, int percentage) {
    if (percentage >= 85) return dudeColors.mint;
    if (percentage >= 75) return dudeColors.skyBlue;
    return dudeColors.peach;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dudeColors = DudeColors.of(context);
    final trackColor = theme.brightness == Brightness.light
        ? dudeColors.border.withValues(alpha: 0.65)
        : dudeColors.border;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DudeSectionHeader(
          title: 'Attendance Overview',
          actionText: 'View all',
          onAction: onViewAll,
        ),
        const SizedBox(height: AppSpacing.xs),
        DudeCard(
          child: Column(
            children: [
              for (var i = 0; i < items.length; i++) ...[
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        items[i].subject,
                        style: theme.textTheme.titleSmall,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Text(
                      '${items[i].percentage}%',
                      style: theme.textTheme.labelLarge?.copyWith(
                        color: theme.colorScheme.primary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xs),
                ClipRRect(
                  borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
                  child: LinearProgressIndicator(
                    value: items[i].percentage / 100,
                    minHeight: 8,
                    backgroundColor: trackColor,
                    valueColor: AlwaysStoppedAnimation<Color>(
                      _barColor(dudeColors, items[i].percentage),
                    ),
                  ),
                ),
                if (i < items.length - 1) const SizedBox(height: AppSpacing.md),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
