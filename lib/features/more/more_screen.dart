import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/widgets/dude_card.dart';
import '../../core/widgets/dude_gradient_background.dart';
import '../../core/widgets/dude_section_header.dart';

/// Hub screen listing secondary destinations kept off the bottom bar.
///
/// Navigation callbacks are injected from [AppRouter] to keep route strings
/// centralized in one place.
class MoreScreen extends StatelessWidget {
  const MoreScreen({
    super.key,
    required this.onOpenTasks,
    required this.onOpenIdeaVault,
    required this.onOpenMoodSpace,
    required this.onOpenSettings,
  });

  final VoidCallback onOpenTasks;
  final VoidCallback onOpenIdeaVault;
  final VoidCallback onOpenMoodSpace;
  final VoidCallback onOpenSettings;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dudeColors = DudeColors.of(context);

    final items = [
      _MoreMenuItem(
        title: 'Tasks',
        subtitle: 'Assignments, reminders, and upcoming deadlines',
        icon: Icons.check_circle_outline_rounded,
        tintColor: dudeColors.peach,
        onTap: onOpenTasks,
      ),
      _MoreMenuItem(
        title: 'Idea Vault',
        subtitle: 'Capture sparks and organize creative thoughts',
        icon: Icons.lightbulb_outline_rounded,
        tintColor: dudeColors.lavender,
        onTap: onOpenIdeaVault,
      ),
      _MoreMenuItem(
        title: 'MoodSpace',
        subtitle: 'Daily check-ins and gentle wellbeing notes',
        icon: Icons.spa_outlined,
        tintColor: dudeColors.mint,
        onTap: onOpenMoodSpace,
      ),
      _MoreMenuItem(
        title: 'Settings',
        subtitle: 'Appearance, preferences, and app info',
        icon: Icons.settings_outlined,
        tintColor: dudeColors.skyBlue,
        onTap: onOpenSettings,
      ),
    ];

    return DudeGradientBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(title: const Text('More')),
        body: SafeArea(
          top: false,
          bottom: false,
          child: ListView(
            padding: AppSpacing.screenPadding,
            children: [
              const DudeSectionHeader(title: 'Explore Dude'),
              const SizedBox(height: AppSpacing.sm),
              for (var i = 0; i < items.length; i++) ...[
                _MoreMenuCard(item: items[i], theme: theme),
                if (i < items.length - 1) const SizedBox(height: AppSpacing.sm),
              ],
              const SizedBox(height: AppSpacing.lg),
            ],
          ),
        ),
      ),
    );
  }
}

class _MoreMenuItem {
  const _MoreMenuItem({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.tintColor,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final Color tintColor;
  final VoidCallback onTap;
}

class _MoreMenuCard extends StatelessWidget {
  const _MoreMenuCard({required this.item, required this.theme});

  final _MoreMenuItem item;
  final ThemeData theme;

  @override
  Widget build(BuildContext context) {
    final dudeColors = DudeColors.of(context);
    final badgeBackground = theme.brightness == Brightness.light
        ? item.tintColor
        : item.tintColor.withValues(alpha: 0.2);

    return DudeCard(
      onTap: item.onTap,
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: badgeBackground,
              borderRadius: BorderRadius.circular(AppSpacing.radiusButton),
            ),
            child: Icon(
              item.icon,
              color: theme.colorScheme.primary,
              size: 22,
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.title,
                  style: theme.textTheme.titleMedium,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: AppSpacing.xxs),
                Text(
                  item.subtitle,
                  style: theme.textTheme.bodySmall,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.xs),
          Icon(
            Icons.chevron_right_rounded,
            color: dudeColors.secondaryText,
          ),
        ],
      ),
    );
  }
}
