import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/widgets/dude_placeholder_screen.dart';

/// Placeholder screen for the MoodSpace destination.
class MoodSpaceScreen extends StatelessWidget {
  const MoodSpaceScreen({super.key, required this.onBack});

  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dudeColors = DudeColors.of(context);

    return DudePlaceholderScreen(
      title: 'MoodSpace',
      phaseLabel: 'Coming soon',
      showAppBarBackButton: true,
      icon: Icons.spa_outlined,
      badgeColor: theme.brightness == Brightness.light
          ? dudeColors.mint
          : dudeColors.mint.withValues(alpha: 0.2),
      heading: 'Check in with how you feel',
      description:
          'Gentle mood logs, calm reflections, and wellbeing patterns will be '
          'built here in a future phase.',
      backButtonLabel: 'Go Back',
      onBackPressed: onBack,
    );
  }
}
