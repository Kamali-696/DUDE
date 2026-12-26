import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/widgets/dude_placeholder_screen.dart';

/// Placeholder screen for the Settings destination.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key, required this.onBack});

  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dudeColors = DudeColors.of(context);

    return DudePlaceholderScreen(
      title: 'Settings',
      phaseLabel: 'Coming soon',
      showAppBarBackButton: true,
      icon: Icons.settings_outlined,
      badgeColor: theme.brightness == Brightness.light
          ? dudeColors.skyBlue
          : dudeColors.skyBlue.withValues(alpha: 0.2),
      heading: 'Make Dude feel like yours',
      description:
          'Theme mode preferences, assistant personalization, and backup '
          'controls will appear here in a future phase.',
      backButtonLabel: 'Go Back',
      onBackPressed: onBack,
    );
  }
}
