import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';

/// Displays a time-aware greeting and the current date at the top of Today.
///
/// Accepts an optional [now] parameter so tests can verify deterministic
/// dates and greetings without depending on the system clock.
class TodayGreetingHeader extends StatelessWidget {
  const TodayGreetingHeader({super.key, this.now});

  final DateTime? now;

  static const List<String> _weekdays = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
  ];

  static const List<String> _months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  String _greetingForHour(int hour) {
    if (hour < 12) return 'Good morning!';
    if (hour < 17) return 'Good afternoon!';
    return 'Good evening!';
  }

  String _formatDate(DateTime date) {
    final weekday = _weekdays[date.weekday - 1];
    final month = _months[date.month - 1];
    return '$weekday, $month ${date.day}';
  }

  @override
  Widget build(BuildContext context) {
    final current = now ?? DateTime.now();
    final theme = Theme.of(context);
    final dudeColors = DudeColors.of(context);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _formatDate(current),
                style: theme.textTheme.labelMedium?.copyWith(
                  color: dudeColors.secondaryText,
                ),
              ),
              const SizedBox(height: AppSpacing.xxs),
              Text(
                _greetingForHour(current.hour),
                style: theme.textTheme.headlineMedium,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: theme.brightness == Brightness.light
                ? dudeColors.lavender
                : dudeColors.lavender.withValues(alpha: 0.2),
            borderRadius: BorderRadius.circular(AppSpacing.radiusButton),
            border: Border.all(color: dudeColors.border),
          ),
          child: Icon(
            current.hour < 18
                ? Icons.wb_sunny_outlined
                : Icons.nights_stay_outlined,
            color: theme.colorScheme.primary,
            size: 22,
          ),
        ),
      ],
    );
  }
}
