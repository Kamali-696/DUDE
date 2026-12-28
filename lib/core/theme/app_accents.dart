import 'package:material_ui/material_ui.dart';

/// A vivid colour identity used for colour-blocked surfaces.
///
/// Every feature (and every subject) owns one accent, so colour tells you
/// where you are instead of just decorating the page.
@immutable
class DudeAccent {
  const DudeAccent({
    required this.color,
    required this.ink,
    required this.strong,
    required this.lightSoft,
    required this.darkSoft,
  });

  /// Saturated fill for headers and blocks.
  final Color color;

  /// Readable text/icon colour on top of [color].
  final Color ink;

  /// Readable accent text on light surfaces.
  final Color strong;

  final Color lightSoft;
  final Color darkSoft;

  /// Quiet tint of the accent for the current brightness.
  Color soft(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? darkSoft : lightSoft;

  /// Accent-coloured text/icon for the current brightness.
  Color onSurface(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
      // Dark accents such as slate need a bigger lift to stay readable.
      ? Color.lerp(
          color,
          Colors.white,
          color.computeLuminance() < 0.1 ? 0.7 : 0.35,
        )!
      : strong;
}

abstract final class DudeAccents {
  static const DudeAccent sun = DudeAccent(
    color: Color(0xFFFFC53D),
    ink: Color(0xFF2B1B00),
    strong: Color(0xFF8A5A00),
    lightSoft: Color(0xFFFFF0C7),
    darkSoft: Color(0xFF3D3118),
  );
  static const DudeAccent blue = DudeAccent(
    color: Color(0xFF4263F5),
    ink: Color(0xFFFFFFFF),
    strong: Color(0xFF2F4FDB),
    lightSoft: Color(0xFFDFE6FF),
    darkSoft: Color(0xFF232C5E),
  );
  static const DudeAccent green = DudeAccent(
    color: Color(0xFF2CCB9A),
    ink: Color(0xFF00281C),
    strong: Color(0xFF007453),
    lightSoft: Color(0xFFCDF5E6),
    darkSoft: Color(0xFF143C35),
  );
  static const DudeAccent coral = DudeAccent(
    color: Color(0xFFFF7F62),
    ink: Color(0xFF35100A),
    strong: Color(0xFFB23A1F),
    lightSoft: Color(0xFFFFE0D8),
    darkSoft: Color(0xFF47252A),
  );
  static const DudeAccent pink = DudeAccent(
    color: Color(0xFFFF7DAE),
    ink: Color(0xFF3A0A1E),
    strong: Color(0xFFAD2660),
    lightSoft: Color(0xFFFFDDE9),
    darkSoft: Color(0xFF46203B),
  );
  static const DudeAccent violet = DudeAccent(
    color: Color(0xFF7C5CF5),
    ink: Color(0xFFFFFFFF),
    strong: Color(0xFF5B3BD6),
    lightSoft: Color(0xFFE9E2FF),
    darkSoft: Color(0xFF2F2760),
  );
  static const DudeAccent slate = DudeAccent(
    color: Color(0xFF33365E),
    ink: Color(0xFFFFFFFF),
    strong: Color(0xFF3A3E6B),
    lightSoft: Color(0xFFE3E5F2),
    darkSoft: Color(0xFF2C2E55),
  );

  static const List<DudeAccent> _rotation = [
    blue,
    coral,
    green,
    violet,
    sun,
    pink,
  ];

  /// Stable colour for a database row (subject, note…), so the same subject
  /// always looks the same on every screen.
  static DudeAccent forId(int id) => _rotation[id.abs() % _rotation.length];
}
