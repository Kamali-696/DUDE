import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/widgets/dude_placeholder_screen.dart';

/// Placeholder screen for the Tasks destination.
class TasksScreen extends StatelessWidget {
  const TasksScreen({super.key, required this.onBack});

  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dudeColors = DudeColors.of(context);

    return DudePlaceholderScreen(
      title: 'Tasks',
      phaseLabel: 'Coming soon',
      showAppBarBackButton: true,
      icon: Icons.check_circle_outline_rounded,
      badgeColor: theme.brightness == Brightness.light
          ? dudeColors.peach
          : dudeColors.peach.withValues(alpha: 0.2),
      heading: 'Stay gently on top of deadlines',
      description:
          'Task lists, due dates, priority tags, and completion history will '
          'be added in a future phase.',
      backButtonLabel: 'Go Back',
      onBackPressed: onBack,
    );
  }
}
