import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/dude_card.dart';
import '../../../core/widgets/dude_section_header.dart';
import '../data/today_sample_data.dart';

/// Shows a compact preview of today's schedule with a link to Schedule.
class TodayScheduleSection extends StatelessWidget {
  const TodayScheduleSection({
    super.key,
    required this.items,
    required this.onViewAll,
  });

  final List<SampleScheduleItem> items;
  final VoidCallback onViewAll;

  Color _accentColor(DudeColors dudeColors, SamplePastelAccent accent) {
    return switch (accent) {
      SamplePastelAccent.lavender => dudeColors.lavender,
      SamplePastelAccent.mint => dudeColors.mint,
      SamplePastelAccent.skyBlue => dudeColors.skyBlue,
      SamplePastelAccent.peach => dudeColors.peach,
    };
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dudeColors = DudeColors.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DudeSectionHeader(
          title: "Today's Schedule",
          actionText: 'View all',
          onAction: onViewAll,
        ),
        const SizedBox(height: AppSpacing.xs),
        DudeCard(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.xs,
          ),
          child: Column(
            children: [
              for (var i = 0; i < items.length; i++) ...[
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Container(
                        width: 4,
                        height: 40,
                        decoration: BoxDecoration(
                          color: _accentColor(dudeColors, items[i].accent),
                          borderRadius: BorderRadius.circular(
                            AppSpacing.radiusPill,
                          ),
                        ),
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
                              '${items[i].timeRange} · ${items[i].location}',
                              style: theme.textTheme.bodySmall,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                if (i < items.length - 1) const Divider(height: 1),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
