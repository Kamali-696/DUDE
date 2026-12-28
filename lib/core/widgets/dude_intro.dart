import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import 'dude_feature_header.dart';
import 'dude_mascot.dart';

/// Opening animation: the tide rises and fills ";DUDE" like a glass while Dude
/// floats in on his back and winks. Then the sea sweeps up into the app.
///
/// The waves keep rolling until [ready], so it doubles as a loading state. A
/// tap skips it.
class DudeIntro extends StatefulWidget {
  const DudeIntro({super.key, required this.ready, required this.onDone});

  /// The centred word; drawn once empty and once filled.
  static const wordKey = ValueKey('dude-intro-word');

  final bool ready;
  final VoidCallback onDone;

  @override
  State<DudeIntro> createState() => _DudeIntroState();
}

class _DudeIntroState extends State<DudeIntro> with TickerProviderStateMixin {
  /// The tide is in by here; the rest of [_play] is one seamless wave that
  /// repeats while loading.
  static const _tideIn = 0.55;
  static const _wordSize = 84.0;
  static const _otterWidth = 190.0;

  late final AnimationController _play = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2400),
  )..addStatusListener(_onPlayed);

  late final AnimationController _leave =
      AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 520),
      )..addStatusListener((status) {
        if (status.isCompleted) widget.onDone();
      });

  bool _started = false;

  void _onPlayed(AnimationStatus status) {
    if (!status.isCompleted) return;
    if (widget.ready) {
      _leave.forward();
    } else if (!MediaQuery.disableAnimationsOf(context)) {
      _play.forward(from: _tideIn);
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (MediaQuery.disableAnimationsOf(context)) {
      // Reduced motion: show the finished picture briefly, then fade.
      _play.value = 1;
      if (widget.ready) _leave.forward();
    } else {
      _play.forward();
    }
  }

  @override
  void didUpdateWidget(DudeIntro oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.ready && !oldWidget.ready && _play.isCompleted) {
      _leave.forward();
    }
  }

  @override
  void dispose() {
    _play.dispose();
    _leave.dispose();
    super.dispose();
  }

  Widget _word(BuildContext context, Color color) => Center(
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          ';DUDE',
          key: DudeIntro.wordKey,
          textScaler: TextScaler.noScaling,
          style: Theme.of(context).textTheme.displayLarge?.copyWith(
            fontSize: _wordSize,
            height: 1,
            letterSpacing: 2,
            color: color,
          ),
        ),
      ),
    ),
  );

  Widget _scene(BuildContext context, Size size) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final still = MediaQuery.disableAnimationsOf(context);
    final ink = Theme.of(context).colorScheme.onSurface;
    final play = _play.value;

    // One whole turn over the repeating part, so the loop has no seam.
    final phase = 2 * math.pi * (play - _tideIn) / (1 - _tideIn);
    final tide = Curves.easeInOutCubic.transform(
      (play / _tideIn).clamp(0.0, 1.0),
    );
    final sweep = still ? 0.0 : Curves.easeInCubic.transform(_leave.value);

    // The sea settles just above the word, then sweeps off the top.
    final low = size.height + 30;
    final high = size.height / 2 - _wordSize * 0.72;
    final level = low + (high - low) * tide - (high + 160) * sweep;

    final front = _Wave(level: level, phase: phase, height: 9);
    final back = _Wave(level: level - 9, phase: 1.6 - phase, height: 11);

    final drift = Curves.easeOutCubic.transform(
      (play / _tideIn).clamp(0.0, 1.0),
    );
    final centre = size.width / 2;
    final otterX = -_otterWidth + (centre + _otterWidth) * drift;
    const otterHeight = _otterWidth * DudeMascot.floatingAspect;

    return Stack(
      fit: StackFit.expand,
      children: [
        _word(context, ink.withValues(alpha: 0.14)),
        ClipPath(
          clipper: back,
          child: ColoredBox(
            color: dark ? const Color(0xFF3B3F8F) : const Color(0xFFCFE3FF),
          ),
        ),
        Positioned(
          left: otterX - _otterWidth / 2,
          // The water crosses him near his chin, whatever the swell.
          top: front.yAt(otterX, size.width) - otterHeight * 0.83,
          child: Transform.rotate(
            angle: front.slopeAt(otterX, size.width) * 0.8,
            child: DudeMascot.floating(
              size: _otterWidth,
              look: play > 0.66 ? MascotLook.winking : MascotLook.cheerful,
            ),
          ),
        ),
        ClipPath(
          clipper: front,
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                stops: const [0.3, 0.6, 1],
                colors: dark
                    ? const [
                        Color(0xFF4C63C9),
                        Color(0xFF4A3F9E),
                        Color(0xFF241F55),
                      ]
                    : const [
                        Color(0xFFAEE6F5),
                        Color(0xFFC9C6FF),
                        Color(0xFFFFCFE6),
                      ],
              ),
            ),
            child: CustomPaint(
              painter: _Bubbles(play),
              child: _word(context, dark ? Colors.white : ink),
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final ink = Theme.of(context).colorScheme.onSurface;
    return BlockSemantics(
      child: Semantics(
        label: 'Dude is loading',
        child: ExcludeSemantics(
          child: AnnotatedRegion<SystemUiOverlayStyle>(
            value: statusBarStyleFor(ink),
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () {
                if (widget.ready) _leave.forward();
              },
              child: AnimatedBuilder(
                animation: Listenable.merge([_play, _leave]),
                builder: (context, _) => Opacity(
                  // Fade once the sea covers most of the screen.
                  opacity: 1 - ((_leave.value - 0.55) / 0.45).clamp(0.0, 1.0),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: DudeColors.of(context).backgroundGradient,
                    ),
                    child: Material(
                      type: MaterialType.transparency,
                      child: LayoutBuilder(
                        builder: (context, box) => _scene(context, box.biggest),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Everything below a rolling waterline.
class _Wave extends CustomClipper<Path> {
  const _Wave({required this.level, required this.phase, required this.height});

  final double level;
  final double phase;
  final double height;

  double yAt(double x, double width) =>
      level + height * math.sin(x / width * 2.6 * math.pi + phase);

  double slopeAt(double x, double width) =>
      height *
      math.cos(x / width * 2.6 * math.pi + phase) *
      (2.6 * math.pi / width);

  @override
  Path getClip(Size size) {
    final path = Path()..moveTo(0, yAt(0, size.width));
    for (var x = 6.0; x < size.width + 6; x += 6) {
      path.lineTo(x, yAt(x, size.width));
    }
    return path
      ..lineTo(size.width + 6, size.height)
      ..lineTo(0, size.height)
      ..close();
  }

  @override
  bool shouldReclip(_Wave oldClipper) =>
      oldClipper.level != level || oldClipper.phase != phase;
}

/// Bubbles drifting up through the water.
class _Bubbles extends CustomPainter {
  const _Bubbles(this.play);

  final double play;

  @override
  void paint(Canvas canvas, Size size) {
    for (final (x, start, radius) in const [
      (0.12, 0.1, 7.0),
      (0.27, 0.65, 4.0),
      (0.44, 0.35, 5.5),
      (0.63, 0.85, 8.0),
      (0.78, 0.2, 4.5),
      (0.9, 0.55, 6.0),
    ]) {
      // A whole number of trips per repeat keeps the loop seamless.
      final trip =
          (start +
              (play - _DudeIntroState._tideIn) /
                  (1 - _DudeIntroState._tideIn)) %
          1;
      final at = Offset(
        size.width * x + 5 * math.sin(trip * 2 * math.pi),
        size.height * (1 - 0.42 * trip),
      );
      final fade = math.sin(math.pi * trip);
      canvas.drawCircle(
        at,
        radius,
        Paint()..color = Colors.white.withValues(alpha: 0.38 * fade),
      );
    }
  }

  @override
  bool shouldRepaint(_Bubbles oldDelegate) => oldDelegate.play != play;
}
