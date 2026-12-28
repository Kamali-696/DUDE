import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// Small prop drawn next to the mascot.
enum MascotProp { none, tear, zzz, sparks, coffee, question }

/// Every number needed to draw one expression of the mascot.
///
/// Expressions are plain values, so any two of them can be blended — that is
/// what makes the face morph when the mood changes.
@immutable
class MascotLook {
  const MascotLook({
    required this.color,
    this.eyeOpen = 1,
    this.happyEyes = 0,
    this.wink = 0,
    this.gazeX = 0,
    this.gazeSplit = 0,
    this.smile = 0.6,
    this.mouthOpen = 0,
    this.brow = 0,
    this.lean = 0,
    this.squash = 0,
    this.cheeks = 1,
    this.prop = MascotProp.none,
  });

  final Color color;

  /// 0 = closed, 1 = wide open.
  final double eyeOpen;

  /// 0 = round eyes, 1 = upturned `^ ^` eyes.
  final double happyEyes;

  /// 1 = right eye closed in a wink.
  final double wink;
  final double gazeX;

  /// Sends the pupils in different directions.
  final double gazeSplit;

  /// -1 = frown, 1 = grin.
  final double smile;
  final double mouthOpen;

  /// Negative = worried, positive = cross, 0 = hidden.
  final double brow;
  final double lean;
  final double squash;
  final double cheeks;
  final MascotProp prop;

  static const cheerful = MascotLook(
    color: Color(0xFFFFC53D),
    smile: 0.9,
    mouthOpen: 0.55,
    gazeX: -0.3,
  );

  /// The logo face: a wink, like the `;` in ";DUDE".
  static const winking = MascotLook(
    color: Color(0xFFFFC53D),
    wink: 1,
    smile: 1,
    mouthOpen: 0.6,
  );
  static const delighted = MascotLook(
    color: Color(0xFFFF7DAE),
    happyEyes: 1,
    smile: 1,
    mouthOpen: 0.7,
  );
  static const sleepy = MascotLook(
    color: Color(0xFFA99BFF),
    eyeOpen: 0,
    smile: 0.35,
    squash: 0.12,
    lean: -0.06,
    prop: MascotProp.zzz,
  );
  static const sad = MascotLook(
    color: Color(0xFF7FA8FF),
    smile: -0.7,
    brow: -0.9,
    gazeX: -0.2,
    squash: 0.1,
    cheeks: 0.3,
    prop: MascotProp.tear,
  );
  static const jealous = MascotLook(
    color: Color(0xFF8BD450),
    eyeOpen: 0.5,
    gazeX: 1,
    smile: -0.35,
    brow: 0.8,
    lean: 0.05,
    cheeks: 0.2,
  );
  static const distracted = MascotLook(
    color: Color(0xFFFF9A5C),
    gazeX: 0.2,
    gazeSplit: 0.9,
    smile: 0.1,
    mouthOpen: 0.5,
    lean: 0.09,
    prop: MascotProp.question,
  );
  static const energetic = MascotLook(
    color: Color(0xFFFFC53D),
    smile: 1,
    mouthOpen: 1,
    squash: -0.12,
    prop: MascotProp.sparks,
  );
  static const relaxed = MascotLook(
    color: Color(0xFF4FD9AE),
    eyeOpen: 0,
    smile: 0.7,
    lean: -0.04,
    prop: MascotProp.coffee,
  );

  static MascotLook lerp(MascotLook a, MascotLook b, double t) {
    double mix(double x, double y) => x + (y - x) * t;
    return MascotLook(
      color: Color.lerp(a.color, b.color, t)!,
      eyeOpen: mix(a.eyeOpen, b.eyeOpen),
      happyEyes: mix(a.happyEyes, b.happyEyes),
      wink: mix(a.wink, b.wink),
      gazeX: mix(a.gazeX, b.gazeX),
      gazeSplit: mix(a.gazeSplit, b.gazeSplit),
      smile: mix(a.smile, b.smile),
      mouthOpen: mix(a.mouthOpen, b.mouthOpen),
      brow: mix(a.brow, b.brow),
      lean: mix(a.lean, b.lean),
      squash: mix(a.squash, b.squash),
      cheeks: mix(a.cheeks, b.cheeks),
      prop: t < 0.5 ? a.prop : b.prop,
    );
  }
}

class _LookTween extends Tween<MascotLook> {
  _LookTween({super.end});

  @override
  MascotLook lerp(double t) => MascotLook.lerp(begin!, end!, t);
}

enum _Pose { sitting, floating, logo }

/// Dude himself: a painted sea otter who morphs between [MascotLook]s.
///
/// All motion is finite (it plays when the look changes, then rests), so it
/// costs nothing while idle.
class DudeMascot extends StatelessWidget {
  const DudeMascot({super.key, required this.look, this.size = 120})
    : _pose = _Pose.sitting;

  /// Lying on his back in the water, the way otters rest. [size] is the width;
  /// the height is [floatingAspect] of it and props are not drawn.
  const DudeMascot.floating({super.key, required this.look, this.size = 180})
    : _pose = _Pose.floating;

  /// The logo: winking over a planner page with everything ticked off.
  const DudeMascot.logo({super.key, this.size = 120})
    : look = MascotLook.winking,
      _pose = _Pose.logo;

  static const floatingAspect = 0.6;

  final MascotLook look;
  final double size;
  final _Pose _pose;

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    return ExcludeSemantics(
      child: TweenAnimationBuilder<MascotLook>(
        tween: _LookTween(end: look),
        duration: still ? Duration.zero : const Duration(milliseconds: 550),
        curve: Curves.easeOutBack,
        builder: (context, value, _) => CustomPaint(
          size: Size(
            size,
            _pose == _Pose.floating ? size * floatingAspect : size,
          ),
          painter: _MascotPainter(value, pose: _pose),
        ),
      ),
    );
  }
}

class _MascotPainter extends CustomPainter {
  const _MascotPainter(this.look, {required this.pose});

  final MascotLook look;
  final _Pose pose;

  static const _ink = Color(0xFF2B1B1E);
  static const _cream = Color(0xFFFFEBD3);

  /// Brown fur that picks up a hint of the mood colour.
  Color get _fur => Color.lerp(const Color(0xFF94664F), look.color, 0.12)!;
  Color get _darkFur => Color.lerp(_fur, _ink, 0.32)!;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    if (pose == _Pose.floating) {
      canvas.scale(size.width / 160);
      _paintFloating(canvas);
      canvas.restore();
      return;
    }

    // Drawn on a 100×100 grid; the feet stand on y = 94.
    canvas.scale(size.width / 100);
    if (pose == _Pose.logo) {
      _paintLogo(canvas);
      canvas.restore();
      return;
    }
    _oval(canvas, 50, 94, 58, 7, _ink.withValues(alpha: 0.16));

    canvas.save();
    canvas.translate(50, 90);
    canvas.rotate(look.lean);
    canvas.scale(1 + look.squash * 0.5, 1 - look.squash);
    canvas.translate(-50, -90);
    _tail(canvas);
    _body(canvas);
    _head(canvas);
    canvas.restore();

    _prop(canvas);
    canvas.restore();
  }

  void _oval(
    Canvas canvas,
    double x,
    double y,
    double width,
    double height,
    Color color, [
    double angle = 0,
  ]) {
    canvas.save();
    canvas.translate(x, y);
    canvas.rotate(angle);
    canvas.drawOval(
      Rect.fromCenter(center: Offset.zero, width: width, height: height),
      Paint()..color = color,
    );
    canvas.restore();
  }

  Paint _furPaint(Rect bounds) => Paint()
    ..shader = LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [
        Color.lerp(_fur, Colors.white, 0.18)!,
        _fur,
        Color.lerp(_fur, _ink, 0.14)!,
      ],
    ).createShader(bounds);

  void _tail(Canvas canvas) {
    canvas.drawPath(
      Path()
        ..moveTo(62, 78)
        ..cubicTo(74, 84, 84, 80, 91, 78)
        ..cubicTo(98, 77, 98, 85, 92, 89)
        ..cubicTo(84, 94, 72, 94, 58, 93)
        ..close(),
      Paint()..color = _darkFur,
    );
  }

  void _body(Canvas canvas) {
    const bounds = Rect.fromLTWH(25, 56, 50, 37);
    canvas.drawPath(
      Path()
        ..moveTo(33, 58)
        ..cubicTo(24, 70, 22, 93, 40, 93)
        ..lineTo(60, 93)
        ..cubicTo(78, 93, 76, 70, 67, 58)
        ..close(),
      _furPaint(bounds),
    );
    _oval(canvas, 50, 80, 32, 25, _cream);
    for (final side in const [-1.0, 1.0]) {
      final x = 50 + side * 14;
      _oval(canvas, x, 91.5, 17, 8.5, _darkFur, side * 0.12);
    }
    _shell(canvas, const Offset(50, 86), 9);
    for (final side in const [-1.0, 1.0]) {
      _oval(canvas, 50 + side * 14, 77, 19, 9.5, _darkFur, side * -0.55);
    }
  }

  /// The favourite shell every sea otter carries, in the mood's colour.
  void _shell(Canvas canvas, Offset base, double r) {
    final fan = Path()..moveTo(base.dx - r * 0.3, base.dy);
    for (var i = 0; i < 5; i++) {
      Offset rim(double step) {
        final a = math.pi * (1.06 + 0.88 * step / 5);
        return base +
            Offset(math.cos(a) * r, math.sin(a) * r * 1.25 - r * 0.15);
      }

      final from = rim(i.toDouble());
      final to = rim(i + 1.0);
      if (i == 0) fan.lineTo(from.dx, from.dy);
      fan.arcToPoint(to, radius: Radius.circular(r * 0.3));
    }
    fan
      ..lineTo(base.dx + r * 0.3, base.dy)
      ..close();
    canvas.drawPath(
      fan,
      Paint()..color = Color.lerp(look.color, Colors.white, 0.12)!,
    );
    final ridge = Paint()
      ..color = Color.lerp(look.color, _ink, 0.35)!
      ..style = PaintingStyle.stroke
      ..strokeWidth = r * 0.12
      ..strokeCap = StrokeCap.round;
    for (final x in const [-0.5, 0.0, 0.5]) {
      canvas.drawLine(
        base + Offset(x * r * 0.3, -r * 0.15),
        base + Offset(x * r, -r * (1.02 - x.abs() * 0.3)),
        ridge,
      );
    }
  }

  void _head(Canvas canvas) {
    // Tiny ears, set low on the sides.
    for (final side in const [-1.0, 1.0]) {
      _oval(canvas, 50 + side * 33, 29, 11, 13, _darkFur, side * 0.5);
    }

    // A little tuft that never lies flat.
    canvas.drawPath(
      Path()
        ..moveTo(44, 18)
        ..quadraticBezierTo(45, 12, 42, 10)
        ..quadraticBezierTo(48, 10, 50, 13)
        ..quadraticBezierTo(51, 9, 55, 7)
        ..quadraticBezierTo(54, 12, 57, 18)
        ..close(),
      Paint()..color = _fur,
    );

    const bounds = Rect.fromLTWH(14, 14, 72, 56);
    canvas.drawPath(
      Path()
        ..moveTo(50, 14)
        ..cubicTo(72, 14, 86, 27, 86, 45)
        ..cubicTo(86, 62, 71, 70, 50, 70)
        ..cubicTo(29, 70, 14, 62, 14, 45)
        ..cubicTo(14, 27, 28, 14, 50, 14)
        ..close(),
      _furPaint(bounds),
    );

    // Sea otters have pale faces, with a puffy muzzle under a wide nose.
    canvas.drawPath(
      Path()
        ..moveTo(50, 29)
        ..cubicTo(68, 28, 81, 35, 81, 48)
        ..cubicTo(81, 61, 67, 67.5, 50, 67.5)
        ..cubicTo(33, 67.5, 19, 61, 19, 48)
        ..cubicTo(19, 35, 32, 28, 50, 29)
        ..close(),
      Paint()..color = _cream,
    );
    for (final side in const [-1.0, 1.0]) {
      _oval(canvas, 50 + side * 8, 55.5, 20, 16, const Color(0xFFFFF9F0));
    }
    _face(canvas);
  }

  void _face(Canvas canvas) {
    final line = Paint()
      ..color = _ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.8
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final cheek = const Color(0xFFFF5C77)
        .withValues(alpha: (0.34 * look.cheeks).clamp(0.0, 1.0));
    _oval(canvas, 27.5, 54, 10, 6.5, cheek);
    _oval(canvas, 72.5, 54, 10, 6.5, cheek);

    for (final side in const [-1.0, 1.0]) {
      final open = look.eyeOpen.clamp(0.0, 1.1);
      final upturned = look.happyEyes > 0.5 || (side > 0 && look.wink > 0.5);
      final socket = Offset(50 + side * 16, 43);
      if (upturned || open < 0.18) {
        // Curved eyes: ^ when delighted, ‿ when asleep.
        final bend = upturned ? -7.0 : 5.0;
        canvas.drawPath(
          Path()
            ..moveTo(socket.dx - 5.5, socket.dy + 1)
            ..quadraticBezierTo(
              socket.dx,
              socket.dy + 1 + bend,
              socket.dx + 5.5,
              socket.dy + 1,
            ),
          line,
        );
      } else {
        // Big glossy eyes: the whole eye moves to look around.
        final eye = socket.translate(
          look.gazeX * 2.4 + side * look.gazeSplit * 2,
          -side * look.gazeSplit * 2.4,
        );
        final round = Rect.fromCenter(center: eye, width: 11.5, height: 13.5);
        canvas.save();
        // A lowered lid cuts the eye off from above.
        canvas.clipRect(
          Rect.fromLTRB(
            round.left - 1,
            round.bottom - round.height * open,
            round.right + 1,
            round.bottom + 1,
          ),
        );
        canvas.drawOval(round, Paint()..color = _ink);
        final glint = Paint()..color = Colors.white;
        canvas.drawCircle(
          eye.translate(-1.8 + look.gazeX, -2.6 + (1 - open) * 4),
          2.3,
          glint,
        );
        canvas.drawCircle(eye.translate(2, 2.8), 1.2, glint);
        canvas.restore();
        if (open < 0.8) {
          final lid = round.bottom - round.height * open;
          canvas.drawLine(
            Offset(round.left - 0.5, lid),
            Offset(round.right + 0.5, lid),
            line,
          );
        }
      }

      if (look.brow.abs() > 0.1) {
        // Negative brows rise towards the nose, positive ones dip.
        final tilt = look.brow * 2.6 * side;
        canvas.drawLine(
          Offset(socket.dx - 5, socket.dy - 11 + tilt),
          Offset(socket.dx + 5, socket.dy - 11 - tilt),
          line,
        );
      }

      final whisker = Paint()
        ..color = _ink.withValues(alpha: 0.45)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.1
        ..strokeCap = StrokeCap.round;
      for (final (dy, end) in const [(56.0, 54.5), (59.0, 60.5)]) {
        canvas.drawLine(
          Offset(50 + side * 25, dy),
          Offset(50 + side * 40, end),
          whisker,
        );
      }
    }

    _mouth(canvas, line);

    canvas.drawPath(
      Path()
        ..moveTo(42.5, 47)
        ..quadraticBezierTo(50, 42.5, 57.5, 47)
        ..quadraticBezierTo(57.5, 51.5, 50, 54)
        ..quadraticBezierTo(42.5, 51.5, 42.5, 47)
        ..close(),
      Paint()..color = _ink,
    );
    _oval(canvas, 47.5, 47, 4.5, 1.8, Colors.white.withValues(alpha: 0.6));
    for (final side in const [-1.0, 1.0]) {
      for (final (dx, y) in const [(11.0, 53.5), (14.0, 56.5)]) {
        _oval(canvas, 50 + side * dx, y, 1.5, 1.5, _ink.withValues(alpha: 0.4));
      }
    }
  }

  void _mouth(Canvas canvas, Paint line) {
    const y = 57.0;
    if (look.mouthOpen > 0.15) {
      final depth = 3 + look.mouthOpen * 6.5;
      final mouth = look.smile > 0.4
          ? (Path()
              ..moveTo(42.5, y - 0.5)
              ..quadraticBezierTo(46.5, y + 1.5, 50, y - 1)
              ..quadraticBezierTo(53.5, y + 1.5, 57.5, y - 0.5)
              ..quadraticBezierTo(57, y + depth, 50, y + depth)
              ..quadraticBezierTo(43, y + depth, 42.5, y - 0.5)
              ..close())
          : (Path()..addOval(
              Rect.fromCenter(
                center: const Offset(50, y + 3),
                width: 7,
                height: 3 + look.mouthOpen * 7,
              ),
            ));
      canvas.drawPath(mouth, Paint()..color = _ink);
      canvas.save();
      canvas.clipPath(mouth);
      _oval(canvas, 50, y + depth, 10, 7, const Color(0xFFFF6B81));
      canvas.restore();
    } else if (look.smile >= 0) {
      // The otter "w".
      final bend = 2 + look.smile * 4;
      canvas.drawPath(
        Path()
          ..moveTo(42, y)
          ..quadraticBezierTo(46, y + bend, 50, y - 0.5)
          ..quadraticBezierTo(54, y + bend, 58, y),
        line,
      );
    } else {
      canvas.drawPath(
        Path()
          ..moveTo(44, y + 4)
          ..quadraticBezierTo(50, y + 4 + look.smile * 7, 56, y + 4),
        line,
      );
    }
  }

  void _paintLogo(Canvas canvas) {
    final page = RRect.fromRectAndRadius(
      const Rect.fromLTWH(20, 53, 60, 43),
      const Radius.circular(9),
    );
    canvas.drawRRect(
      page.shift(const Offset(0, 2)),
      Paint()..color = _ink.withValues(alpha: 0.16),
    );

    canvas.save();
    canvas.translate(50, 32);
    canvas.scale(0.94);
    canvas.translate(-50, -42);
    _head(canvas);
    _pencil(canvas);
    canvas.restore();

    canvas.drawRRect(page, Paint()..color = Colors.white);
    canvas.drawPath(
      Path()
        ..moveTo(37, 76)
        ..lineTo(46.5, 85.5)
        ..lineTo(64, 67),
      Paint()
        ..color = const Color(0xFF6A56D4)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 8
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
    for (final side in const [-1.0, 1.0]) {
      _oval(canvas, 50 + side * 21, 55, 15, 11, _darkFur, side * 0.15);
    }
  }

  /// Tucked behind his left ear.
  void _pencil(Canvas canvas) {
    canvas.save();
    canvas.translate(20, 22);
    canvas.rotate(-0.95);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(11, -4, 7, 8),
        const Radius.circular(2.5),
      ),
      Paint()..color = const Color(0xFFFF7DAE),
    );
    canvas.drawRect(
      const Rect.fromLTWH(-12, -4, 24, 8),
      Paint()..color = const Color(0xFFFFC53D),
    );
    canvas.drawRect(
      const Rect.fromLTWH(-12, 0.5, 24, 3.5),
      Paint()..color = const Color(0xFFF2A51F),
    );
    canvas.drawPath(
      Path()
        ..moveTo(-12, -4)
        ..lineTo(-21, 0)
        ..lineTo(-12, 4)
        ..close(),
      Paint()..color = _cream,
    );
    canvas.drawPath(
      Path()
        ..moveTo(-17.4, -1.6)
        ..lineTo(-21, 0)
        ..lineTo(-17.4, 1.6)
        ..close(),
      Paint()..color = _ink,
    );
    canvas.restore();
    _oval(canvas, 17, 29, 11, 13, _darkFur, -0.5);
  }

  /// On a 160×96 grid; the water should cross at about y = 72.
  void _paintFloating(Canvas canvas) {
    // Tail and webbed feet poke out at the far end.
    canvas.drawPath(
      Path()
        ..moveTo(122, 66)
        ..cubicTo(140, 66, 148, 58, 157, 60)
        ..cubicTo(156, 72, 142, 82, 120, 82)
        ..close(),
      Paint()..color = _darkFur,
    );
    for (final (x, angle) in const [(121.0, -0.2), (134.0, 0.2)]) {
      _oval(canvas, x, 53, 12, 24, _darkFur, angle);
      final web = Paint()
        ..color = _fur
        ..strokeWidth = 1.4
        ..strokeCap = StrokeCap.round;
      for (final dx in const [-2.4, 2.4]) {
        canvas.drawLine(Offset(x + dx, 46), Offset(x + dx * 0.6, 53), web);
      }
    }

    const bounds = Rect.fromLTWH(44, 52, 92, 38);
    canvas.drawRRect(
      RRect.fromRectAndRadius(bounds, const Radius.circular(19)),
      _furPaint(bounds),
    );
    _oval(canvas, 95, 62, 62, 20, _cream);
    _shell(canvas, const Offset(94, 60), 12);
    _oval(canvas, 83, 59, 20, 10, _darkFur, 0.25);
    _oval(canvas, 105, 59, 20, 10, _darkFur, -0.25);

    canvas.save();
    canvas.translate(40, 50);
    canvas.rotate(-0.14 + look.lean);
    canvas.scale(0.98);
    canvas.translate(-50, -44);
    _head(canvas);
    canvas.restore();
  }

  void _prop(Canvas canvas) {
    switch (look.prop) {
      case MascotProp.none:
        break;
      case MascotProp.tear:
        canvas.drawPath(
          Path()
            ..moveTo(29, 51)
            ..cubicTo(35, 59, 33, 64, 29, 64)
            ..cubicTo(25, 64, 23, 59, 29, 51),
          Paint()..color = const Color(0xFF6CC4FF),
        );
      case MascotProp.zzz:
        _glyph(canvas, 'z', const Offset(80, 12), 12);
        _glyph(canvas, 'z', const Offset(88, -3), 17);
      case MascotProp.question:
        _glyph(canvas, '?', const Offset(84, -4), 24);
      case MascotProp.sparks:
        for (final (x, y, r) in const [
          (8.0, 14.0, 7.0),
          (92.0, 10.0, 8.0),
          (95.0, 62.0, 5.0),
          (6.0, 66.0, 4.5),
        ]) {
          _spark(canvas, Offset(x, y), r);
        }
      case MascotProp.coffee:
        final cup = Paint()..color = Colors.white;
        canvas.drawCircle(
          const Offset(91, 78),
          4.5,
          Paint()
            ..color = Colors.white
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.6,
        );
        canvas.drawRRect(
          RRect.fromRectAndCorners(
            const Rect.fromLTWH(72, 71, 18, 17),
            bottomLeft: const Radius.circular(7),
            bottomRight: const Radius.circular(7),
            topLeft: const Radius.circular(2),
            topRight: const Radius.circular(2),
          ),
          cup,
        );
        canvas.drawRect(
          const Rect.fromLTWH(72, 76, 18, 4),
          Paint()..color = const Color(0xFFFF7F62),
        );
        final steam = Paint()
          ..color = Colors.white.withValues(alpha: 0.85)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..strokeCap = StrokeCap.round;
        for (final x in const [77.0, 84.0]) {
          canvas.drawPath(
            Path()
              ..moveTo(x, 67)
              ..cubicTo(x - 3, 63, x + 3, 61, x, 56),
            steam,
          );
        }
    }
  }

  void _glyph(Canvas canvas, String text, Offset at, double size) {
    TextPainter(
        text: TextSpan(
          text: text,
          style: TextStyle(
            fontFamily: 'Bricolage',
            fontSize: size,
            height: 1,
            fontWeight: FontWeight.w800,
            color: Colors.white,
          ),
        ),
        textDirection: TextDirection.ltr,
      )
      ..layout()
      ..paint(canvas, at);
  }

  void _spark(Canvas canvas, Offset c, double r) {
    final path = Path()..moveTo(c.dx, c.dy - r);
    for (var i = 1; i <= 4; i++) {
      final a = -math.pi / 2 + i * math.pi / 2;
      path.quadraticBezierTo(
        c.dx,
        c.dy,
        c.dx + math.cos(a) * r,
        c.dy + math.sin(a) * r,
      );
    }
    canvas.drawPath(path, Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(_MascotPainter oldDelegate) =>
      oldDelegate.look != look || oldDelegate.pose != pose;
}
