import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';

/// Soft pastel full-area gradient container that adapts to light and dark mode.
///
/// Wrap a screen's body (or a showcase panel) in [DudeGradientBackground] to
/// give it Dude's gentle, calm atmosphere without harsh solid fills.
class DudeGradientBackground extends StatelessWidget {
  const DudeGradientBackground({
    super.key,
    required this.child,
    this.gradient,
  });

  final Widget child;
  final Gradient? gradient;

  @override
  Widget build(BuildContext context) {
    final dudeColors = DudeColors.of(context);

    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: gradient ?? dudeColors.backgroundGradient,
      ),
      child: child,
    );
  }
}
