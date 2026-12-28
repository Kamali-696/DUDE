import 'package:material_ui/material_ui.dart';

/// Centralized color tokens for Dude's design system.
///
/// Keeping raw colors here ensures the whole app shares one source of truth
/// instead of scattering hard-coded hex values across widgets.
abstract final class AppColors {
  // Light theme palette
  static const Color lightBackground = Color(0xFFF5F4FB);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightLavender = Color(0xFFE9E2FF);
  static const Color lightMint = Color(0xFFCDF5E6);
  static const Color lightSkyBlue = Color(0xFFDFE6FF);
  static const Color lightPeach = Color(0xFFFFE0D8);
  static const Color lightTextPrimary = Color(0xFF1C1A36);
  static const Color lightAccent = Color(0xFF4B37C8);

  // Light supporting neutrals & semantics
  static const Color lightTextSecondary = Color(0xFF5F5D78);
  static const Color lightBorder = Color(0xFFE2E0EE);
  static const Color lightOnAccent = Color(0xFFFFFFFF);
  static const Color lightError = Color(0xFFC22F4A);
  static const Color lightOnError = Color(0xFFFFFFFF);

  // Dark theme palette
  static const Color darkBackground = Color(0xFF12112A);
  static const Color darkSurface = Color(0xFF1F1E3D);
  static const Color darkLavender = Color(0xFFB8A9FF);
  static const Color darkMint = Color(0xFF6FE3BE);
  static const Color darkSkyBlue = Color(0xFF9DB1FF);
  static const Color darkPeach = Color(0xFFFFA38C);
  static const Color darkTextPrimary = Color(0xFFF1F2F7);
  static const Color darkAccent = Color(0xFFB8A9FF);

  // Dark supporting neutrals & semantics
  static const Color darkTextSecondary = Color(0xFFB4B2CF);
  static const Color darkBorder = Color(0xFF35335C);
  static const Color darkOnAccent = Color(0xFF17142F);
  static const Color darkError = Color(0xFFF299A7);
  static const Color darkOnError = Color(0xFF17142F);

  /// Soft light-mode background gradient (lavender → sky blue → mint).
  static const LinearGradient lightBackgroundGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Color(0xFFF7F5FC),
      Color(0xFFF3F4FC),
      Color(0xFFF1F3FB),
    ],
  );

  /// Soft dark-mode background gradient with calm midnight pastel depth.
  static const LinearGradient darkBackgroundGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Color(0xFF141330),
      Color(0xFF12112A),
      Color(0xFF100F26),
    ],
  );

  /// Subtle lavender-to-sky card gradient for light mode.
  static const LinearGradient lightCardGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [lightLavender, lightSkyBlue],
  );

  /// Subtle tinted card gradient for dark mode that keeps text legible.
  static const LinearGradient darkCardGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Color(0xFF2B2840),
      Color(0xFF232C3C),
    ],
  );

  /// Warm peach-to-lavender accent card gradient for light mode.
  static const LinearGradient lightWarmGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [lightPeach, lightLavender],
  );

  /// Warm tinted card gradient for dark mode.
  static const LinearGradient darkWarmGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Color(0xFF362C2B),
      Color(0xFF2C273D),
    ],
  );
}

/// Custom theme extension for Dude's semantic pastel tokens and gradients.
///
/// Material's built-in [ColorScheme] doesn't have slots for Lavender, Mint,
/// Sky Blue, and Peach. A [ThemeExtension] attaches them directly to
/// [ThemeData] so widgets can read `Theme.of(context).extension<DudeColors>()`
/// and automatically switch between light and dark palettes.
@immutable
class DudeColors extends ThemeExtension<DudeColors> {
  const DudeColors({
    required this.lavender,
    required this.mint,
    required this.skyBlue,
    required this.peach,
    required this.secondaryText,
    required this.border,
    required this.backgroundGradient,
    required this.cardGradient,
    required this.warmGradient,
  });

  final Color lavender;
  final Color mint;
  final Color skyBlue;
  final Color peach;
  final Color secondaryText;
  final Color border;
  final LinearGradient backgroundGradient;
  final LinearGradient cardGradient;
  final LinearGradient warmGradient;

  static const DudeColors light = DudeColors(
    lavender: AppColors.lightLavender,
    mint: AppColors.lightMint,
    skyBlue: AppColors.lightSkyBlue,
    peach: AppColors.lightPeach,
    secondaryText: AppColors.lightTextSecondary,
    border: AppColors.lightBorder,
    backgroundGradient: AppColors.lightBackgroundGradient,
    cardGradient: AppColors.lightCardGradient,
    warmGradient: AppColors.lightWarmGradient,
  );

  static const DudeColors dark = DudeColors(
    lavender: AppColors.darkLavender,
    mint: AppColors.darkMint,
    skyBlue: AppColors.darkSkyBlue,
    peach: AppColors.darkPeach,
    secondaryText: AppColors.darkTextSecondary,
    border: AppColors.darkBorder,
    backgroundGradient: AppColors.darkBackgroundGradient,
    cardGradient: AppColors.darkCardGradient,
    warmGradient: AppColors.darkWarmGradient,
  );

  /// Convenient helper that falls back to [light] if the extension is missing.
  static DudeColors of(BuildContext context) {
    return Theme.of(context).extension<DudeColors>() ??
        (Theme.of(context).brightness == Brightness.dark ? dark : light);
  }

  @override
  DudeColors copyWith({
    Color? lavender,
    Color? mint,
    Color? skyBlue,
    Color? peach,
    Color? secondaryText,
    Color? border,
    LinearGradient? backgroundGradient,
    LinearGradient? cardGradient,
    LinearGradient? warmGradient,
  }) {
    return DudeColors(
      lavender: lavender ?? this.lavender,
      mint: mint ?? this.mint,
      skyBlue: skyBlue ?? this.skyBlue,
      peach: peach ?? this.peach,
      secondaryText: secondaryText ?? this.secondaryText,
      border: border ?? this.border,
      backgroundGradient: backgroundGradient ?? this.backgroundGradient,
      cardGradient: cardGradient ?? this.cardGradient,
      warmGradient: warmGradient ?? this.warmGradient,
    );
  }

  @override
  DudeColors lerp(ThemeExtension<DudeColors>? other, double t) {
    if (other is! DudeColors) return this;
    return DudeColors(
      lavender: Color.lerp(lavender, other.lavender, t)!,
      mint: Color.lerp(mint, other.mint, t)!,
      skyBlue: Color.lerp(skyBlue, other.skyBlue, t)!,
      peach: Color.lerp(peach, other.peach, t)!,
      secondaryText: Color.lerp(secondaryText, other.secondaryText, t)!,
      border: Color.lerp(border, other.border, t)!,
      backgroundGradient: LinearGradient.lerp(
        backgroundGradient,
        other.backgroundGradient,
        t,
      )!,
      cardGradient: LinearGradient.lerp(cardGradient, other.cardGradient, t)!,
      warmGradient: LinearGradient.lerp(warmGradient, other.warmGradient, t)!,
    );
  }
}
