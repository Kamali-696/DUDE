import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/app_accents.dart';
import '../theme/app_colors.dart';
import 'dude_feature_header.dart';
import 'dude_mascot.dart';

/// Opening animation: ";DUDE" bounces into the centre of the screen, Dude pops
/// up behind it and winks, then everything fades into the app.
///
/// The letters keep waving until [ready], so it doubles as a loading state. A
/// tap skips it.
class DudeIntro extends StatefulWidget {
  const DudeIntro({super.key, required this.ready, required this.onDone});

  final bool ready;
  final VoidCallback onDone;

  @override
  State<DudeIntro> createState() => _DudeIntroState();
}

class _DudeIntroState extends State<DudeIntro> with TickerProviderStateMixin {
  static const _letters = [
    (';', DudeAccents.coral),
    ('D', DudeAccents.violet),
    ('U', DudeAccents.blue),
    ('D', DudeAccents.green),
    ('E', DudeAccents.pink),
  ];

  /// Where the repeatable letter wave starts on [_play].
  static const _waveStart = 0.5;

  late final AnimationController _play = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1900),
  )..addStatusListener(_onPlayed);

  late final AnimationController _leave =
      AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 320),
      )..addStatusListener((status) {
        if (status.isCompleted) widget.onDone();
      });

  bool _started = false;

  void _onPlayed(AnimationStatus status) {
    if (!status.isCompleted) return;
    if (widget.ready) {
      _leave.forward();
    } else if (!MediaQuery.disableAnimationsOf(context)) {
      _play.forward(from: _waveStart);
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

  /// Progress of the slice of the timeline from [start] lasting [length].
  double _slice(double start, double length) =>
      ((_play.value - start) / length).clamp(0.0, 1.0);

  Widget _letter(BuildContext context, int index) {
    final (glyph, accent) = _letters[index];
    final enter = _slice(0.04 + index * 0.055, 0.24);
    final wave = _slice(_waveStart + 0.02 + index * 0.05, 0.22);
    final pop = Curves.easeOutBack.transform(enter);
    final lift = 70 * (1 - pop) - 16 * math.sin(math.pi * wave);
    return Transform.translate(
      offset: Offset(0, lift),
      child: Opacity(
        opacity: (enter * 2.5).clamp(0.0, 1.0),
        child: Text(
          glyph,
          style: Theme.of(context).textTheme.displayLarge?.copyWith(
            fontSize: 76,
            height: 1,
            letterSpacing: 0,
            color: accent.color,
          ),
        ),
      ),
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
                builder: (context, _) {
                  final rise = Curves.easeOutBack.transform(_slice(0.3, 0.24));
                  return Opacity(
                    opacity: 1 - _leave.value,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: DudeColors.of(context).backgroundGradient,
                      ),
                      child: Material(
                        type: MaterialType.transparency,
                        child: Center(
                          child: Transform.scale(
                            scale: 1 + 0.12 * _leave.value,
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: MediaQuery.withNoTextScaling(
                                // The word sets the size, so it is exactly
                                // centred; Dude hangs above it.
                                child: Stack(
                                  clipBehavior: Clip.none,
                                  alignment: Alignment.center,
                                  children: [
                                    Positioned(
                                      top: -104 + 80 * (1 - rise),
                                      child: Opacity(
                                        opacity: rise.clamp(0.0, 1.0),
                                        child: DudeMascot(
                                          size: 116,
                                          look: _play.value > 0.62
                                              ? MascotLook.winking
                                              : MascotLook.cheerful,
                                        ),
                                      ),
                                    ),
                                    Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        for (
                                          var i = 0;
                                          i < _letters.length;
                                          i++
                                        )
                                          _letter(context, i),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}
