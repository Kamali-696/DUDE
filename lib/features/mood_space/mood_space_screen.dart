import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_spacing.dart';
import '../../core/widgets/dude_button.dart';
import '../../core/widgets/dude_card.dart';
import '../../core/widgets/dude_feature_header.dart';
import '../../core/widgets/dude_mascot.dart';
import 'data/mood_quotes.dart';
import 'providers/mood_space_providers.dart';

/// MoodSpace: the whole room changes colour with your mood, and Dude makes
/// the matching face while offering a quote.
class MoodSpaceScreen extends ConsumerWidget {
  const MoodSpaceScreen({super.key, required this.onBack});

  final VoidCallback onBack;

  static const _ink = Color(0xFF1C1A36);

  static IconData _iconFor(MoodType mood) => switch (mood) {
    MoodType.sad => Icons.water_drop_rounded,
    MoodType.jealous => Icons.visibility_rounded,
    MoodType.tired => Icons.bedtime_rounded,
    MoodType.distracted => Icons.explore_rounded,
    MoodType.energetic => Icons.bolt_rounded,
    MoodType.happy => Icons.favorite_rounded,
    MoodType.takingABreak => Icons.local_cafe_rounded,
  };

  static MascotLook _lookFor(MoodType mood) => switch (mood) {
    MoodType.sad => MascotLook.sad,
    MoodType.jealous => MascotLook.jealous,
    MoodType.tired => MascotLook.sleepy,
    MoodType.distracted => MascotLook.distracted,
    MoodType.energetic => MascotLook.energetic,
    MoodType.happy => MascotLook.delighted,
    MoodType.takingABreak => MascotLook.relaxed,
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final moodState = ref.watch(moodSpaceProvider);
    final mood = moodState.selectedMood;
    final look = _lookFor(mood);
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final ink = isDark ? Colors.white : _ink;

    // Room colour: a paler (or deeper) version of Dude's own colour.
    final top = isDark
        ? Color.lerp(look.color, const Color(0xFF12112A), 0.62)!
        : Color.lerp(look.color, Colors.white, 0.5)!;
    final bottom = isDark
        ? const Color(0xFF12112A)
        : Color.lerp(const Color(0xFFFCF7FF), look.color, 0.16)!;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: statusBarStyleFor(ink),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 550),
        curve: Curves.easeOut,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [top, bottom],
          ),
        ),
        child: Scaffold(
          backgroundColor: Colors.transparent,
          body: SafeArea(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
              children: [
                Row(
                  children: [
                    DudeRoundIconButton(
                      icon: Icons.arrow_back_rounded,
                      tooltip: 'Back',
                      ink: ink,
                      onPressed: onBack,
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Text(
                        'How are you feeling?',
                        maxLines: 2,
                        style: theme.textTheme.headlineMedium?.copyWith(
                          color: ink,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                Center(child: DudeMascot(look: look, size: 190)),
                const SizedBox(height: AppSpacing.sm),
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final option in MoodType.values)
                      ChoiceChip(
                        avatar: Icon(
                          _iconFor(option),
                          size: 17,
                          color: option == mood
                              ? (isDark ? _ink : Colors.white)
                              : ink,
                        ),
                        label: Text(option.label),
                        selected: option == mood,
                        color: WidgetStateProperty.resolveWith(
                          (states) => states.contains(WidgetState.selected)
                              ? ink
                              : Color.alphaBlend(
                                  Colors.white.withValues(
                                    alpha: isDark ? 0.12 : 0.55,
                                  ),
                                  Color.lerp(top, bottom, 0.5)!,
                                ),
                        ),
                        onSelected: (_) => ref
                            .read(moodSpaceProvider.notifier)
                            .selectMood(option),
                      ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                DudeCard(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      AnimatedSwitcher(
                        duration: const Duration(milliseconds: 300),
                        child: Text(
                          '“${moodState.currentQuote}”',
                          key: ValueKey(moodState.currentQuote),
                          textAlign: TextAlign.center,
                          style: theme.textTheme.headlineSmall?.copyWith(
                            height: 1.35,
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      DudeButton(
                        label: 'Refresh Quote',
                        icon: Icons.refresh_rounded,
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
      ),
    );
  }
}
