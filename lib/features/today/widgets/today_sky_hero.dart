import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/utils/friendly_dates.dart';
import '../../../core/widgets/dude_feature_header.dart';
import '../../../core/widgets/dude_mascot.dart';

/// Colours of the painted landscape for one part of the day.
@immutable
class SkyPhase {
  const SkyPhase({
    required this.sky,
    required this.hills,
    required this.orb,
    this.stars = false,
    this.clouds = 0,
    this.ink = Colors.white,
  });

  final List<Color> sky;
  final List<Color> hills;
  final Color orb;
  final bool stars;
  final double clouds;

  /// Greeting text on top of the sky.
  final Color ink;

  static const dawn = SkyPhase(
    sky: [Color(0xFF5560D8), Color(0xFFC77FC4), Color(0xFFFFC08A)],
    hills: [Color(0xFFB777C2), Color(0xFF7C5CC0), Color(0xFF4B3A96)],
    orb: Color(0xFFFFE3A3),
    clouds: 0.35,
  );
  static const day = SkyPhase(
    sky: [Color(0xFF2B62DE), Color(0xFF55A2F5), Color(0xFFBDE8FF)],
    hills: [Color(0xFF7FD6B4), Color(0xFF37B58C), Color(0xFF16856B)],
    orb: Color(0xFFFFD75E),
    clouds: 0.75,
  );
  static const dusk = SkyPhase(
    sky: [Color(0xFF3E2C8C), Color(0xFFCB4F83), Color(0xFFFFAE62)],
    hills: [Color(0xFFB4476F), Color(0xFF743A7F), Color(0xFF3D2867)],
    orb: Color(0xFFFFD08A),
    clouds: 0.3,
  );
  static const night = SkyPhase(
    sky: [Color(0xFF0D0F33), Color(0xFF232566), Color(0xFF514799)],
    hills: [Color(0xFF3B3A85), Color(0xFF292864), Color(0xFF191843)],
    orb: Color(0xFFF6F0D8),
    stars: true,
    clouds: 0.08,
  );

  // Light mode: the same skies as pastel gradients.
  static const pastelDawn = SkyPhase(
    sky: [Color(0xFFCFC8FF), Color(0xFFFFCFE3), Color(0xFFFFE6C2)],
    hills: [Color(0xFFF3C4E0), Color(0xFFD9BDF5), Color(0xFFBFB2F0)],
    orb: Color(0xFFFFD98A),
    clouds: 0.7,
    ink: Color(0xFF30206E),
  );
  static const pastelDay = SkyPhase(
    sky: [Color(0xFFB5D4FF), Color(0xFFCFE5FF), Color(0xFFFDEBF5)],
    hills: [Color(0xFFCDEFD9), Color(0xFFAFE6CD), Color(0xFF93D9C0)],
    orb: Color(0xFFFFD873),
    clouds: 0.85,
    ink: Color(0xFF1D2A6B),
  );
  static const pastelDusk = SkyPhase(
    sky: [Color(0xFFD3C3FF), Color(0xFFFFC2D6), Color(0xFFFFD9B5)],
    hills: [Color(0xFFF7B9CB), Color(0xFFDDB0E6), Color(0xFFB9A3E6)],
    orb: Color(0xFFFFCB7D),
    clouds: 0.6,
    ink: Color(0xFF40195C),
  );
  static const pastelNight = SkyPhase(
    sky: [Color(0xFFB3B8F7), Color(0xFFCFC3FA), Color(0xFFF7D3EC)],
    hills: [Color(0xFFC6B8F2), Color(0xFFAEA6EA), Color(0xFF9793DE)],
    orb: Color(0xFFFFF6D6),
    stars: true,
    clouds: 0.4,
    ink: Color(0xFF26205F),
  );

  static SkyPhase forHour(int hour, {bool pastel = false}) => switch (hour) {
    >= 5 && < 8 => pastel ? pastelDawn : dawn,
    >= 8 && < 17 => pastel ? pastelDay : day,
    >= 17 && < 20 => pastel ? pastelDusk : dusk,
    _ => pastel ? pastelNight : night,
  };
}

/// Illustrated Today hero: a living sky, the greeting, and Dude delivering
/// the quote of the day.
class TodaySkyHero extends StatefulWidget {
  const TodaySkyHero({
    super.key,
    required this.now,
    required this.quote,
    required this.summary,
    required this.look,
  });

  final DateTime now;
  final String quote;
  final String summary;
  final MascotLook look;

  @override
  State<TodaySkyHero> createState() => _TodaySkyHeroState();
}

class _TodaySkyHeroState extends State<TodaySkyHero>
    with SingleTickerProviderStateMixin {
  late final AnimationController _rise = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  )..forward();

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) _rise.value = 1;
  }

  @override
  void dispose() {
    _rise.dispose();
    super.dispose();
  }

  String get _greeting => switch (widget.now.hour) {
    < 12 => 'Good morning!',
    < 17 => 'Good afternoon!',
    _ => 'Good evening!',
  };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final phase = SkyPhase.forHour(
      widget.now.hour,
      pastel: theme.brightness == Brightness.light,
    );
    final topInset = MediaQuery.paddingOf(context).top;
    final textScale = (MediaQuery.textScalerOf(context).scale(14) / 14).clamp(
      1.0,
      1.6,
    );

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: statusBarStyleFor(phase.ink),
      child: ClipRRect(
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(40)),
        child: SizedBox(
          height: topInset + 284 * textScale,
          child: Stack(
            fit: StackFit.expand,
            children: [
              RepaintBoundary(
                child: CustomPaint(
                  painter: _SkyPainter(
                    phase: phase,
                    hour: widget.now.hour + widget.now.minute / 60,
                    topInset: topInset,
                    scale: textScale,
                    rise: CurvedAnimation(
                      parent: _rise,
                      curve: Curves.easeOutCubic,
                    ),
                  ),
                ),
              ),
              Positioned(
                left: 20,
                right: 20,
                top: topInset + 16,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      FriendlyDates.short(widget.now, now: widget.now),
                      style: theme.textTheme.labelLarge?.copyWith(
                        color: phase.ink,
                      ),
                    ),
                    const SizedBox(height: 4),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        _greeting,
                        style: theme.textTheme.displayLarge?.copyWith(
                          color: phase.ink,
                          fontSize: 40,
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      widget.summary,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: phase.ink,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              Positioned(
                left: 16,
                right: 12,
                bottom: 14,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: Align(
                        alignment: Alignment.bottomRight,
                        child: Padding(
                          padding: const EdgeInsets.only(bottom: 30),
                          child: _SpeechBubble(text: widget.quote),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    DudeMascot(look: widget.look, size: 112),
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

class _SpeechBubble extends StatelessWidget {
  const _SpeechBubble({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: const BoxConstraints(maxWidth: 340),
    child: CustomPaint(
      painter: const _BubblePainter(),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 10, 14, 11),
        child: Text(
          text,
          maxLines: 5,
          overflow: TextOverflow.ellipsis,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
            color: const Color(0xFF1C1A36),
            fontSize: 13.5,
            height: 1.3,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    ),
  );
}

class _BubblePainter extends CustomPainter {
  const _BubblePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..addRRect(
        RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(20)),
      );
    final y = size.height - 24;
    final tail = Path()
      ..moveTo(size.width - 6, y - 9)
      ..quadraticBezierTo(size.width + 4, y, size.width + 13, y + 3)
      ..quadraticBezierTo(size.width + 2, y + 10, size.width - 8, y + 9)
      ..close();
    canvas.drawPath(
      Path.combine(PathOperation.union, path, tail),
      Paint()..color = Colors.white.withValues(alpha: 0.95),
    );
  }

  @override
  bool shouldRepaint(_BubblePainter oldDelegate) => false;
}

class _SkyPainter extends CustomPainter {
  _SkyPainter({
    required this.phase,
    required this.hour,
    required this.topInset,
    required this.scale,
    required this.rise,
  }) : super(repaint: rise);

  final SkyPhase phase;
  final double hour;
  final double topInset;
  final double scale;
  final Animation<double> rise;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: phase.sky,
          stops: const [0, 0.5, 0.85],
        ).createShader(rect),
    );
    if (phase.stars) _stars(canvas, size);
    _orb(canvas, size);
    if (phase.clouds > 0) _clouds(canvas, size);
    _hills(canvas, size);
  }

  void _stars(Canvas canvas, Size size) {
    final random = math.Random(7);
    for (var i = 0; i < 70; i++) {
      final p = Offset(
        random.nextDouble() * size.width,
        random.nextDouble() * size.height * 0.68,
      );
      final glow = random.nextDouble();
      canvas.drawCircle(
        p,
        0.6 + glow * 1.2,
        Paint()
          ..color = Colors.white.withValues(
            alpha: (0.25 + glow * 0.6) * rise.value,
          ),
      );
    }
  }

  void _orb(Canvas canvas, Size size) {
    // The sun travels 5:00 → 20:00; the moon covers the rest of the night.
    final sunUp = hour >= 5 && hour < 20;
    final t = sunUp ? (hour - 5) / 15 : ((hour - 20) % 24) / 9;
    // Stays right of and below the greeting so the text remains readable.
    final x = size.width * (0.7 + 0.2 * t);
    final arc = math.sin(math.pi * t.clamp(0.0, 1.0));
    final restY = topInset + (152 - arc * 32) * scale;
    final y = restY + (size.height * 0.75 - restY) * (1 - rise.value);
    final c = Offset(x, y);

    canvas.drawCircle(
      c,
      92,
      Paint()
        ..shader = RadialGradient(
          colors: [
            phase.orb.withValues(alpha: sunUp ? 0.55 : 0.28),
            phase.orb.withValues(alpha: 0),
          ],
        ).createShader(Rect.fromCircle(center: c, radius: 92)),
    );
    canvas.drawCircle(c, 25, Paint()..color = phase.orb);
    if (!sunUp) {
      final crater = Paint()..color = const Color(0xFFDAD2B4);
      canvas.drawCircle(c.translate(-8, -5), 5, crater);
      canvas.drawCircle(c.translate(7, 7), 6.5, crater);
      canvas.drawCircle(c.translate(8, -10), 3, crater);
    }
  }

  void _clouds(Canvas canvas, Size size) {
    final paint = Paint()..color = Colors.white.withValues(alpha: phase.clouds);
    final drift = 26 * (1 - rise.value);
    void cloud(double x, double y, double s) {
      final o = Offset(size.width * x + drift, topInset + y);
      final path = Path()
        ..addRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(o.dx, o.dy, 62 * s, 16 * s),
            Radius.circular(8 * s),
          ),
        )
        ..addOval(
          Rect.fromCircle(center: o + Offset(22 * s, 3 * s), radius: 12 * s),
        )
        ..addOval(
          Rect.fromCircle(center: o + Offset(39 * s, 1 * s), radius: 15 * s),
        );
      canvas.drawPath(path, paint);
    }

    cloud(0.8, 122, 1);
    cloud(0.42, 112, 0.6);
    cloud(-0.05, 132, 0.85);
  }

  void _hills(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    void hill(Color color, double top, List<double> k) {
      canvas.drawPath(
        Path()
          ..moveTo(0, top + k[0])
          ..cubicTo(w * .25, top + k[1], w * .4, top + k[2], w * .6, top + k[3])
          ..cubicTo(w * .78, top + k[4], w * .9, top + k[5], w, top + k[6])
          ..lineTo(w, h)
          ..lineTo(0, h)
          ..close(),
        Paint()..color = color,
      );
    }

    hill(phase.hills[0], h - 104, const [18, -30, 30, 8, -16, -8, 14]);
    hill(phase.hills[1], h - 72, const [-10, 14, 26, 6, -18, -14, 0]);
    hill(phase.hills[2], h - 42, const [10, -8, 14, 12, 4, -10, -6]);
  }

  @override
  bool shouldRepaint(_SkyPainter old) =>
      old.phase != phase ||
      old.hour != hour ||
      old.topInset != topInset ||
      old.scale != scale;
}
