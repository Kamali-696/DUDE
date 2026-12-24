import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/dude_button.dart';
import '../../core/widgets/dude_card.dart';
import '../../core/widgets/dude_empty_state.dart';
import '../../core/widgets/dude_gradient_background.dart';
import '../../core/widgets/dude_section_header.dart';
import '../../core/widgets/dude_text_field.dart';

/// Temporary Phase 1 development screen for previewing Dude's design system.
///
/// This is **not** the final Today dashboard and contains no real features or
/// bottom navigation. It will be replaced once navigation and features begin
/// in later phases.
class DesignPreviewScreen extends StatefulWidget {
  const DesignPreviewScreen({super.key});

  @override
  State<DesignPreviewScreen> createState() => _DesignPreviewScreenState();
}

class _DesignPreviewScreenState extends State<DesignPreviewScreen> {
  // Null means "follow the inherited app/device ThemeMode.system".
  Brightness? _previewBrightness;

  void _cyclePreviewBrightness() {
    setState(() {
      _previewBrightness = switch (_previewBrightness) {
        null => Brightness.light,
        Brightness.light => Brightness.dark,
        Brightness.dark => null,
      };
    });
  }

  IconData get _previewModeIcon => switch (_previewBrightness) {
    null => Icons.brightness_auto_rounded,
    Brightness.light => Icons.light_mode_rounded,
    Brightness.dark => Icons.dark_mode_rounded,
  };

  String get _previewModeLabel => switch (_previewBrightness) {
    null => 'System',
    Brightness.light => 'Light',
    Brightness.dark => 'Dark',
  };

  @override
  Widget build(BuildContext context) {
    final effectiveTheme = switch (_previewBrightness) {
      null => Theme.of(context),
      Brightness.light => AppTheme.lightTheme,
      Brightness.dark => AppTheme.darkTheme,
    };

    return Theme(
      data: effectiveTheme,
      child: Builder(
        builder: (context) => _DesignPreviewBody(
          modeIcon: _previewModeIcon,
          modeLabel: _previewModeLabel,
          onCycleMode: _cyclePreviewBrightness,
        ),
      ),
    );
  }
}

class _DesignPreviewBody extends StatelessWidget {
  const _DesignPreviewBody({
    required this.modeIcon,
    required this.modeLabel,
    required this.onCycleMode,
  });

  final IconData modeIcon;
  final String modeLabel;
  final VoidCallback onCycleMode;

  void _showPreviewMessage(BuildContext context, String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textTheme = theme.textTheme;
    final dudeColors = DudeColors.of(context);
    final isLight = theme.brightness == Brightness.light;

    final swatches = [
      (
        'Background',
        isLight ? '#F4F1FA' : '#171923',
        theme.scaffoldBackgroundColor,
      ),
      ('Surface', isLight ? '#FFFFFF' : '#242735', theme.colorScheme.surface),
      ('Lavender', isLight ? '#E8E1F5' : '#B9A6DD', dudeColors.lavender),
      ('Mint', isLight ? '#DDECE5' : '#9CCBB3', dudeColors.mint),
      ('Sky Blue', isLight ? '#DFEAF7' : '#A9C5E8', dudeColors.skyBlue),
      ('Peach', isLight ? '#F8E8D8' : '#E8B995', dudeColors.peach),
      (
        'Text',
        isLight ? '#26334A' : '#F1F2F7',
        theme.colorScheme.onSurface,
      ),
      ('Accent', isLight ? '#7556A6' : '#B9A6DD', theme.colorScheme.primary),
    ];

    return DudeGradientBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          title: const Text('Dude Design Preview'),
          actions: [
            TextButton.icon(
              onPressed: onCycleMode,
              icon: Icon(modeIcon, size: 18),
              label: Text(modeLabel),
            ),
            const SizedBox(width: AppSpacing.xs),
          ],
        ),
        body: SafeArea(
          top: false,
          child: ListView(
            padding: AppSpacing.screenPadding,
            children: [
              // Intro banner showcasing soft gradient background card
              DudeCard(
                gradient: dudeColors.cardGradient,
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Phase 1 · Design System', style: textTheme.labelMedium),
                    const SizedBox(height: AppSpacing.xs),
                    Text('Dude Pastel Minimalist', style: textTheme.headlineMedium),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      'Temporary preview of colors, typography, spacing, and '
                      'reusable widgets. Tap "$modeLabel" in the top bar to '
                      'cycle System, Light, and Dark modes.',
                      style: textTheme.bodyMedium?.copyWith(
                        color: dudeColors.secondaryText,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.lg),

              // Pastel palette
              const DudeSectionHeader(title: 'Pastel Colors'),
              const SizedBox(height: AppSpacing.sm),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: swatches.length,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  mainAxisSpacing: AppSpacing.sm,
                  crossAxisSpacing: AppSpacing.sm,
                  childAspectRatio: 2.35,
                ),
                itemBuilder: (context, index) {
                  final (name, hex, color) = swatches[index];
                  return _ColorSwatchTile(name: name, hex: hex, color: color);
                },
              ),
              const SizedBox(height: AppSpacing.lg),

              // Gradient samples
              const DudeSectionHeader(title: 'Gradient Surfaces'),
              const SizedBox(height: AppSpacing.sm),
              Row(
                children: [
                  Expanded(
                    child: DudeCard(
                      gradient: dudeColors.cardGradient,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Calm', style: textTheme.titleSmall),
                          const SizedBox(height: AppSpacing.xxs),
                          Text('Lavender → Sky', style: textTheme.bodySmall),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: DudeCard(
                      gradient: dudeColors.warmGradient,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Warm', style: textTheme.titleSmall),
                          const SizedBox(height: AppSpacing.xxs),
                          Text('Peach → Lavender', style: textTheme.bodySmall),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),

              // Typography
              const DudeSectionHeader(title: 'Typography'),
              const SizedBox(height: AppSpacing.sm),
              DudeCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Display Large · 36sp', style: textTheme.displayLarge),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      'Headline Medium · 24sp',
                      style: textTheme.headlineMedium,
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text('Title Large · 18sp', style: textTheme.titleLarge),
                    const SizedBox(height: AppSpacing.xs),
                    Text('Title Medium · 16sp', style: textTheme.titleMedium),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      'Body Large · 16sp — Friendly, readable copy for everyday '
                      'assistant notes and summaries.',
                      style: textTheme.bodyLarge,
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      'Body Medium · 14sp — Supporting descriptions and details.',
                      style: textTheme.bodyMedium,
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      'Label Medium · 12sp — Metadata & subtle captions',
                      style: textTheme.labelMedium,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.lg),

              // Cards
              DudeSectionHeader(
                title: 'Cards',
                actionText: 'Sample',
                onAction: () => _showPreviewMessage(
                  context,
                  'Section header action tapped',
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              DudeCard(
                onTap: () => _showPreviewMessage(context, 'Surface card tapped'),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Default Surface Card', style: textTheme.titleMedium),
                    const SizedBox(height: AppSpacing.xxs),
                    Text(
                      '16dp radius, subtle border, gentle shadow, tap enabled.',
                      style: textTheme.bodyMedium?.copyWith(
                        color: dudeColors.secondaryText,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Row(
                children: [
                  Expanded(
                    child: DudeCard(
                      backgroundColor: isLight
                          ? dudeColors.mint
                          : dudeColors.mint.withValues(alpha: 0.16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Mint Card', style: textTheme.titleSmall),
                          const SizedBox(height: AppSpacing.xxs),
                          Text('Tinted surface', style: textTheme.bodySmall),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: DudeCard(
                      backgroundColor: isLight
                          ? dudeColors.peach
                          : dudeColors.peach.withValues(alpha: 0.16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Peach Card', style: textTheme.titleSmall),
                          const SizedBox(height: AppSpacing.xxs),
                          Text('Warm highlight', style: textTheme.bodySmall),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),

              // Buttons
              const DudeSectionHeader(title: 'Buttons'),
              const SizedBox(height: AppSpacing.sm),
              DudeCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    DudeButton(
                      label: 'Primary Action',
                      icon: Icons.auto_awesome_rounded,
                      isFullWidth: true,
                      onPressed: () =>
                          _showPreviewMessage(context, 'Primary button tapped'),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    DudeButton(
                      label: 'Secondary Action',
                      variant: DudeButtonVariant.secondary,
                      isFullWidth: true,
                      onPressed: () => _showPreviewMessage(
                        context,
                        'Secondary button tapped',
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    const Row(
                      children: [
                        Expanded(
                          child: DudeButton(
                            label: 'Disabled Primary',
                            onPressed: null,
                          ),
                        ),
                        SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: DudeButton(
                            label: 'Disabled Alt',
                            variant: DudeButtonVariant.secondary,
                            onPressed: null,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.lg),

              // Text fields
              const DudeSectionHeader(title: 'Text Fields'),
              const SizedBox(height: AppSpacing.sm),
              const DudeCard(
                child: Column(
                  children: [
                    DudeTextField(
                      label: 'Display Name',
                      hint: 'How should Dude greet you?',
                      prefixIcon: Icons.person_outline_rounded,
                    ),
                    SizedBox(height: AppSpacing.md),
                    DudeTextField(
                      label: 'Quick Note',
                      hint: 'Type something calm and clear...',
                      helperText: 'Supports helper text and validation states.',
                      maxLines: 2,
                    ),
                    SizedBox(height: AppSpacing.md),
                    DudeTextField(
                      label: 'Disabled Field',
                      hint: 'Not editable right now',
                      enabled: false,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.lg),

              // Empty state
              const DudeSectionHeader(title: 'Empty State'),
              const SizedBox(height: AppSpacing.sm),
              DudeCard(
                padding: EdgeInsets.zero,
                child: DudeEmptyState(
                  icon: Icons.wb_sunny_outlined,
                  title: 'All clear for now',
                  description:
                      'When items arrive in later phases, Dude will show them '
                      'here in a calm, easy-to-scan layout.',
                  action: DudeButton(
                    label: 'Preview Action',
                    variant: DudeButtonVariant.secondary,
                    onPressed: () =>
                        _showPreviewMessage(context, 'Empty state action tapped'),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.xl),
            ],
          ),
        ),
      ),
    );
  }
}

class _ColorSwatchTile extends StatelessWidget {
  const _ColorSwatchTile({
    required this.name,
    required this.hex,
    required this.color,
  });

  final String name;
  final String hex;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final dudeColors = DudeColors.of(context);

    return DudeCard(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.xs,
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
              border: Border.all(color: dudeColors.border),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: textTheme.titleSmall,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(hex, style: textTheme.bodySmall),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
