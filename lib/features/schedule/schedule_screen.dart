import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/widgets/dude_placeholder_screen.dart';

/// Placeholder screen for the Schedule destination.
class ScheduleScreen extends StatelessWidget {
  const ScheduleScreen({super.key, required this.onBackToToday});

  final VoidCallback onBackToToday;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dudeColors = DudeColors.of(context);

    return DudePlaceholderScreen(
      title: 'Schedule',
      phaseLabel: 'Coming soon',
      icon: Icons.calendar_today_rounded,
      badgeColor: theme.brightness == Brightness.light
          ? dudeColors.skyBlue
          : dudeColors.skyBlue.withValues(alpha: 0.2),
      heading: 'Your timetable lives here',
      description:
          'Daily classes, study blocks, and reminders will be organized in a '
          'calm timeline view in a future phase.',
      backButtonLabel: 'Back to Today',
      onBackPressed: onBackToToday,
    );
  }
}
