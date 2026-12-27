import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/widgets/dude_button.dart';
import '../../core/widgets/dude_card.dart';
import '../../core/widgets/dude_gradient_background.dart';
import '../../core/widgets/dude_section_header.dart';
import 'data/mood_quotes.dart';
import 'providers/mood_space_providers.dart';

/// MoodSpace screen (Phase 9) offering offline, mood-matched motivational
/// quotes with non-repeating quote refresh.
class MoodSpaceScreen extends ConsumerWidget {
  const MoodSpaceScreen({super.key, required this.onBack});

  final VoidCallback onBack;

  IconData _iconForMood(MoodType mood) {
    return switch (mood) {
      MoodType.sad => Icons.cloud_outlined,
      MoodType.jealous => Icons.balance_rounded,
      MoodType.tired => Icons.bedtime_outlined,
      MoodType.distracted => Icons.explore_outlined,
      MoodType.energetic => Icons.bolt_rounded,
      MoodType.happy => Icons.sentiment_satisfied_rounded,
      MoodType.takingABreak => Icons.local_cafe_outlined,
    };
  }

  Color _tintForMood(DudeColors dudeColors, MoodType mood) {
    return switch (mood) {
      MoodType.sad => dudeColors.skyBlue,
      MoodType.jealous => dudeColors.lavender,
      MoodType.tired => dudeColors.lavender,
      MoodType.distracted => dudeColors.peach,
      MoodType.energetic => dudeColors.peach,
      MoodType.happy => dudeColors.mint,
      MoodType.takingABreak => dudeColors.mint,
    };
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final moodState = ref.watch(moodSpaceProvider);
    final theme = Theme.of(context);
    final dudeColors = DudeColors.of(context);
    final isLight = theme.brightness == Brightness.light;
    final activeTint = _tintForMood(dudeColors, moodState.selectedMood);

    return DudeGradientBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          title: const Text('MoodSpace'),
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_rounded),
            tooltip: 'Back',
            onPressed: onBack,
          ),
        ),
        body: SafeArea(
          top: false,
          child: ListView(
            padding: AppSpacing.screenPadding,
            children: [
              const DudeSectionHeader(title: 'How are you feeling?'),
              const SizedBox(height: AppSpacing.sm),
              Wrap(
                spacing: AppSpacing.xs,
                runSpacing: AppSpacing.xs,
                children: [
                  for (final mood in MoodType.values)
                    ChoiceChip(
                      avatar: Icon(_iconForMood(mood), size: 18),
                      label: Text(mood.label),
                      selected: moodState.selectedMood == mood,
                      onSelected: (_) =>
                          ref.read(moodSpaceProvider.notifier).selectMood(mood),
                    ),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),
              DudeCard(
                gradient: dudeColors.cardGradient,
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.sm,
                        vertical: AppSpacing.xxs,
                      ),
                      decoration: BoxDecoration(
                        color: isLight
                            ? activeTint
                            : activeTint.withValues(alpha: 0.25),
                        borderRadius: BorderRadius.circular(
                          AppSpacing.radiusPill,
                        ),
                      ),
                      child: Text(
                        moodState.selectedMood.label,
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: theme.colorScheme.onSurface,
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Text(
                      '“${moodState.currentQuote}”',
                      style: theme.textTheme.titleLarge,
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    DudeButton(
                      label: 'Refresh Quote',
                      icon: Icons.refresh_rounded,
                      variant: DudeButtonVariant.secondary,
                      isFullWidth: true,
                      onPressed: () =>
                          ref.read(moodSpaceProvider.notifier).refreshQuote(),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
