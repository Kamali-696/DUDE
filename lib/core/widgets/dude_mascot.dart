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

/// The Dude himself: a painted blob who morphs between [MascotLook]s.
///
/// All motion is finite (it plays when the look changes, then rests), so it
/// costs nothing while idle.
class DudeMascot extends StatelessWidget {
  const DudeMascot({super.key, required this.look, this.size = 120});

  final MascotLook look;
  final double size;

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    return ExcludeSemantics(
      child: TweenAnimationBuilder<MascotLook>(
        tween: _LookTween(end: look),
        duration: still ? Duration.zero : const Duration(milliseconds: 550),
        curve: Curves.easeOutBack,
        builder: (context, value, _) => CustomPaint(
          size: Size.square(size),
          painter: _MascotPainter(value),
        ),
      ),
    );
  }
}

class _MascotPainter extends CustomPainter {
  const _MascotPainter(this.look);

  final MascotLook look;

  static const _ink = Color(0xFF241A2E);

  @override
  void paint(Canvas canvas, Size size) {
    // Drawn on a 100×100 grid; the feet stand on y = 94.
    canvas.save();
    canvas.scale(size.width / 100);

    canvas.drawOval(
      Rect.fromCenter(center: const Offset(50, 94), width: 54, height: 7),
      Paint()..color = _ink.withValues(alpha: 0.16),
    );

    final dark = Color.lerp(look.color, _ink, 0.28)!;
    for (final x in const [38.0, 61.0]) {
      canvas.drawOval(
        Rect.fromCenter(center: Offset(x, 90.5), width: 17, height: 9),
        Paint()..color = dark,
      );
    }

    canvas.translate(50, 90);
    canvas.rotate(look.lean);
    canvas.scale(1 + look.squash * 0.5, 1 - look.squash);
    canvas.translate(-50, -90);

    _sprout(canvas, dark);
    _body(canvas);
    _face(canvas);
    canvas.restore();

    canvas.save();
    canvas.scale(size.width / 100);
    _prop(canvas);
    canvas.restore();
  }

  void _sprout(Canvas canvas, Color dark) {
    final stem = Path()
      ..moveTo(50, 26)
      ..quadraticBezierTo(49, 16, 55, 10);
    canvas.drawPath(
      stem,
      Paint()
        ..color = dark
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawCircle(const Offset(56, 9), 5, Paint()..color = look.color);
    canvas.drawCircle(
      const Offset(54.6, 7.6),
      1.6,
      Paint()..color = Colors.white.withValues(alpha: 0.7),
    );
  }

  void _body(Canvas canvas) {
    final body = Path()
      ..moveTo(50, 22)
      ..cubicTo(72, 21, 83, 38, 84, 60)
      ..cubicTo(85, 82, 74, 91, 50, 91)
      ..cubicTo(26, 91, 15, 82, 16, 60)
      ..cubicTo(17, 38, 28, 23, 50, 22)
      ..close();
    canvas.drawPath(
      body,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color.lerp(look.color, Colors.white, 0.22)!,
            look.color,
            Color.lerp(look.color, _ink, 0.1)!,
          ],
          stops: const [0, 0.5, 1],
        ).createShader(const Rect.fromLTWH(16, 22, 68, 69)),
    );
    canvas.save();
    canvas.translate(31, 36);
    canvas.rotate(-0.7);
    canvas.drawOval(
      Rect.fromCenter(center: Offset.zero, width: 15, height: 6),
      Paint()..color = Colors.white.withValues(alpha: 0.45),
    );
    canvas.restore();
  }

  void _face(Canvas canvas) {
    final line = Paint()
      ..color = _ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;

    final cheek = Paint()
      ..color = const Color(0xFFFF4F6D)
          .withValues(alpha: (0.32 * look.cheeks).clamp(0.0, 1.0));
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(27, 63), width: 10, height: 6.5),
      cheek,
    );
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(73, 63), width: 10, height: 6.5),
      cheek,
    );

    for (final side in const [-1.0, 1.0]) {
      final eye = Offset(50 + side * 13.5, 52);
      final open = look.eyeOpen.clamp(0.0, 1.1);
      final upturned = look.happyEyes > 0.5 || (side > 0 && look.wink > 0.5);
      if (upturned || open < 0.18) {
        // Curved eyes: ^ when delighted, ‿ when asleep.
        final bend = upturned ? -6.0 : 4.5;
        canvas.drawPath(
          Path()
            ..moveTo(eye.dx - 5.5, eye.dy)
            ..quadraticBezierTo(eye.dx, eye.dy + bend, eye.dx + 5.5, eye.dy),
          line,
        );
      } else {
        final rect = Rect.fromCenter(center: eye, width: 14, height: 16 * open);
        canvas.drawOval(rect, Paint()..color = Colors.white);
        canvas.save();
        canvas.clipPath(Path()..addOval(rect));
        final pupil = eye.translate(
          look.gazeX * 3 + side * look.gazeSplit * 3,
          -side * look.gazeSplit * 2.4,
        );
        canvas.drawCircle(pupil, 4.6, Paint()..color = _ink);
        canvas.drawCircle(
          pupil.translate(-1.5, -1.7),
          1.5,
          Paint()..color = Colors.white,
        );
        canvas.restore();
      }

      if (look.brow.abs() > 0.1) {
        final tilt = look.brow * 3.2 * side;
        canvas.drawLine(
          Offset(eye.dx - 5.5, eye.dy - 12 - tilt * -1),
          Offset(eye.dx + 5.5, eye.dy - 12 - tilt),
          line,
        );
      }
    }

    final bend = look.smile * 7;
    const y = 67.0;
    if (look.mouthOpen > 0.15) {
      final depth = 5 + look.mouthOpen * 9;
      final mouth = look.smile > 0.4
          ? (Path()
              ..moveTo(41, y - 1)
              ..quadraticBezierTo(50, y + 1.5, 59, y - 1)
              ..quadraticBezierTo(58, y + depth, 50, y + depth)
              ..quadraticBezierTo(42, y + depth, 41, y - 1)
              ..close())
          : (Path()..addOval(
              Rect.fromCenter(
                center: const Offset(50, y + 3),
                width: 8,
                height: 4 + look.mouthOpen * 9,
              ),
            ));
      canvas.drawPath(mouth, Paint()..color = _ink);
      canvas.save();
      canvas.clipPath(mouth);
      canvas.drawOval(
        Rect.fromCenter(center: Offset(50, y + depth), width: 13, height: 9),
        Paint()..color = const Color(0xFFFF6B81),
      );
      canvas.restore();
    } else {
      canvas.drawPath(
        Path()
          ..moveTo(42, y - bend * 0.35)
          ..quadraticBezierTo(50, y + bend, 58, y - bend * 0.35),
        line,
      );
    }
  }

  void _prop(Canvas canvas) {
    switch (look.prop) {
      case MascotProp.none:
        break;
      case MascotProp.tear:
        canvas.drawPath(
          Path()
            ..moveTo(31, 62)
            ..cubicTo(37, 70, 35, 75, 31, 75)
            ..cubicTo(27, 75, 25, 70, 31, 62),
          Paint()..color = const Color(0xFFD9F1FF),
        );
      case MascotProp.zzz:
        _glyph(canvas, 'z', const Offset(74, 22), 13);
        _glyph(canvas, 'z', const Offset(83, 8), 18);
      case MascotProp.question:
        _glyph(canvas, '?', const Offset(79, 6), 24);
      case MascotProp.sparks:
        for (final (x, y, r) in const [
          (12.0, 28.0, 7.0),
          (88.0, 24.0, 9.0),
          (92.0, 50.0, 5.0),
          (7.0, 54.0, 4.5),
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
  bool shouldRepaint(_MascotPainter oldDelegate) => oldDelegate.look != look;
}
