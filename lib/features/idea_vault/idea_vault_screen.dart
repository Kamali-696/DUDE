import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/widgets/dude_placeholder_screen.dart';

/// Placeholder screen for the Idea Vault destination.
class IdeaVaultScreen extends StatelessWidget {
  const IdeaVaultScreen({super.key, required this.onBack});

  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dudeColors = DudeColors.of(context);

    return DudePlaceholderScreen(
      title: 'Idea Vault',
      phaseLabel: 'Coming soon',
      showAppBarBackButton: true,
      icon: Icons.lightbulb_outline_rounded,
      badgeColor: theme.brightness == Brightness.light
          ? dudeColors.lavender
          : dudeColors.lavender.withValues(alpha: 0.2),
      heading: 'Save every spark before it fades',
      description:
          'Brainstorms, project sketches, and tags for future exploration will '
          'live here in a future phase.',
      backButtonLabel: 'Go Back',
      onBackPressed: onBack,
    );
  }
}
