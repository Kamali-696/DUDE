import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/widgets/dude_placeholder_screen.dart';

/// Placeholder screen for the Attendance destination.
class AttendanceScreen extends StatelessWidget {
  const AttendanceScreen({super.key, required this.onBackToToday});

  final VoidCallback onBackToToday;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dudeColors = DudeColors.of(context);

    return DudePlaceholderScreen(
      title: 'Attendance',
      phaseLabel: 'Coming soon',
      icon: Icons.fact_check_rounded,
      badgeColor: theme.brightness == Brightness.light
          ? dudeColors.mint
          : dudeColors.mint.withValues(alpha: 0.2),
      heading: 'Track attendance effortlessly',
      description:
          'Subject-wise attendance percentages, safe-skip guidance, and quick '
          'daily check-ins will appear here in a future phase.',
      backButtonLabel: 'Back to Today',
      onBackPressed: onBackToToday,
    );
  }
}
