import 'package:material_ui/material_ui.dart';

/// 8dp-based spacing, padding, and border-radius constants for Dude.
///
/// Using named tokens instead of raw numbers (like `16` or `24`) keeps margins,
/// padding, and rounded corners rhythmic and effortless to update app-wide.
abstract final class AppSpacing {
  // Base 8dp scale (with one 4dp micro-step for tight icon/label pairing).
  static const double xxs = 4;
  static const double xs = 8;
  static const double sm = 12;
  static const double md = 16;
  static const double lg = 24;
  static const double xl = 32;
  static const double xxl = 40;
  static const double xxxl = 48;

  // Component sizing
  static const double buttonHeight = 52;
  static const double screenHorizontalPadding = md;

  // Common EdgeInsets presets
  static const EdgeInsets screenPadding = EdgeInsets.symmetric(
    horizontal: screenHorizontalPadding,
    vertical: md,
  );
  static const EdgeInsets cardPadding = EdgeInsets.all(md);
  static const EdgeInsets buttonPadding = EdgeInsets.symmetric(
    horizontal: lg,
    vertical: sm,
  );
  static const EdgeInsets inputPadding = EdgeInsets.symmetric(
    horizontal: md,
    vertical: md,
  );

  // Corner radii (26dp cards, 18dp buttons & inputs)
  static const double radiusSm = 10;
  static const double radiusButton = 18;
  static const double radiusInput = 18;
  static const double radiusCard = 26;
  static const double radiusPill = 999;

  static const BorderRadius cardBorderRadius = BorderRadius.all(
    Radius.circular(radiusCard),
  );
  static const BorderRadius buttonBorderRadius = BorderRadius.all(
    Radius.circular(radiusButton),
  );
  static const BorderRadius inputBorderRadius = BorderRadius.all(
    Radius.circular(radiusInput),
  );
}
