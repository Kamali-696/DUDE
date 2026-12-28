import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_accents.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/widgets/dude_bits.dart';
import '../../core/widgets/dude_card.dart';
import '../../core/widgets/dude_feature_header.dart';
import '../../core/widgets/dude_gradient_background.dart';
import '../../core/widgets/dude_mascot.dart';
import '../idea_vault/providers/ideas_providers.dart';
import '../tasks/providers/tasks_providers.dart';

/// Hub for Dude's secondary destinations, laid out as a colourful bento.
///
/// Navigation callbacks are injected from [AppRouter] to keep route strings
/// centralized in one place.
class MoreScreen extends ConsumerWidget {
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
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final settingsBlock = DudeAccents.slate.block(context);
    final tasks = ref.watch(allTasksProvider).asData?.value ?? const [];
    final pending = tasks.where((t) => !t.isCompleted).length;
    final ideas = ref.watch(allIdeasProvider).asData?.value.length ?? 0;

    return DudeGradientBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: ListView(
          padding: EdgeInsets.zero,
          children: [
            const DudeFeatureHeader(
              title: 'Explore Dude',
              subtitle: 'Everything else, one tap away.',
              accent: DudeAccents.violet,
              motif: DudeMotif.dots,
            ),
            Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Column(
                children: [
                  SizedBox(
                    height: 316,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(
                          child: DudeEntrance(
                            child: _Tile(
                              title: 'MoodSpace',
                              subtitle: 'Check in, get a lift',
                              accent: DudeAccents.green,
                              onTap: onOpenMoodSpace,
                              art: const Center(
                                child: DudeMascot(
                                  look: MascotLook.delighted,
                                  size: 134,
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Expanded(
                                child: DudeEntrance(
                                  index: 1,
                                  child: _Tile(
                                    title: 'Tasks',
                                    subtitle: pending == 0
                                        ? 'Nothing pending'
                                        : '$pending pending',
                                    accent: DudeAccents.pink,
                                    onTap: onOpenTasks,
                                    art: const _IconArt(
                                      icon: Icons.task_alt_rounded,
                                      accent: DudeAccents.pink,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: AppSpacing.sm),
                              Expanded(
                                child: DudeEntrance(
                                  index: 2,
                                  child: _Tile(
                                    title: 'Idea Vault',
                                    subtitle: ideas == 0
                                        ? 'Save a spark'
                                        : '$ideas saved',
                                    accent: DudeAccents.sun,
                                    onTap: onOpenIdeaVault,
                                    art: const _IconArt(
                                      icon: Icons.lightbulb_rounded,
                                      accent: DudeAccents.sun,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  DudeEntrance(
                    index: 3,
                    child: DudeCard(
                      onTap: onOpenSettings,
                      gradient: settingsBlock.gradient,
                      padding: const EdgeInsets.all(18),
                      child: Row(
                        children: [
                          Icon(
                            Icons.tune_rounded,
                            color: settingsBlock.ink,
                            size: 28,
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Settings',
                                  style: theme.textTheme.titleLarge?.copyWith(
                                    color: settingsBlock.ink,
                                  ),
                                ),
                                Text(
                                  'Light or dark, alerts, backup',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: settingsBlock.ink.withValues(
                                      alpha: 0.85,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Icon(
                            Icons.arrow_forward_rounded,
                            color: settingsBlock.ink,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.lock_rounded,
                        size: 15,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          'Everything stays on your device.',
                          style: theme.textTheme.bodySmall,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({
    required this.title,
    required this.subtitle,
    required this.accent,
    required this.art,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final DudeAccent accent;
  final Widget art;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final block = accent.block(context);
    return DudeCard(
      onTap: onTap,
      gradient: block.gradient,
      padding: EdgeInsets.zero,
      child: ClipRRect(
        borderRadius: AppSpacing.cardBorderRadius,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Positioned.fill(bottom: 48, child: art),
            Positioned(
              left: 16,
              right: 12,
              bottom: 14,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      title,
                      style: theme.textTheme.headlineSmall?.copyWith(
                        color: block.ink,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: block.ink.withValues(alpha: 0.85),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Oversized, cropped icon used as tile artwork.
class _IconArt extends StatelessWidget {
  const _IconArt({required this.icon, required this.accent});

  final IconData icon;
  final DudeAccent accent;

  @override
  Widget build(BuildContext context) => Stack(
    clipBehavior: Clip.none,
    children: [
      Positioned(
        right: -18,
        top: -16,
        child: Transform.rotate(
          angle: 0.2,
          child: Icon(
            icon,
            size: 112,
            color: Colors.white.withValues(alpha: 0.55),
          ),
        ),
      ),
    ],
  );
}
