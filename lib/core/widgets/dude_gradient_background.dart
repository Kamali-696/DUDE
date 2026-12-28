import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';

/// Quiet full-area canvas; the colour on top of it comes from the content.
class DudeGradientBackground extends StatelessWidget {
  const DudeGradientBackground({super.key, required this.child, this.gradient});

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
