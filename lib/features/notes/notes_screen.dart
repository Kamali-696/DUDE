import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/widgets/dude_placeholder_screen.dart';

/// Placeholder screen for the Notes destination.
class NotesScreen extends StatelessWidget {
  const NotesScreen({super.key, required this.onBackToToday});

  final VoidCallback onBackToToday;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dudeColors = DudeColors.of(context);

    return DudePlaceholderScreen(
      title: 'Notes',
      phaseLabel: 'Coming soon',
      icon: Icons.sticky_note_2_rounded,
      badgeColor: theme.brightness == Brightness.light
          ? dudeColors.peach
          : dudeColors.peach.withValues(alpha: 0.2),
      heading: 'A quiet space for your notes',
      description:
          'Quick thoughts, class summaries, and pinned checklists will live '
          'here with local search in a future phase.',
      backButtonLabel: 'Back to Today',
      onBackPressed: onBackToToday,
    );
  }
}
