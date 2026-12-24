import 'package:material_ui/material_ui.dart';

/// Centralized color tokens for Dude's Pastel Minimalist design system.
///
/// Keeping raw colors here ensures the whole app shares one source of truth
/// instead of scattering hard-coded hex values across widgets.
abstract final class AppColors {
  // Light theme palette
  static const Color lightBackground = Color(0xFFF4F1FA);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightLavender = Color(0xFFE8E1F5);
  static const Color lightMint = Color(0xFFDDECE5);
  static const Color lightSkyBlue = Color(0xFFDFEAF7);
  static const Color lightPeach = Color(0xFFF8E8D8);
  static const Color lightTextPrimary = Color(0xFF26334A);
  static const Color lightAccent = Color(0xFF7556A6);

  // Light supporting neutrals & semantics
  static const Color lightTextSecondary = Color(0xFF5C677D);
  static const Color lightBorder = Color(0xFFE3DDF0);
  static const Color lightOnAccent = Color(0xFFFFFFFF);
  static const Color lightError = Color(0xFFB5485B);
  static const Color lightOnError = Color(0xFFFFFFFF);

  // Dark theme palette
  static const Color darkBackground = Color(0xFF171923);
  static const Color darkSurface = Color(0xFF242735);
  static const Color darkLavender = Color(0xFFB9A6DD);
  static const Color darkMint = Color(0xFF9CCBB3);
  static const Color darkSkyBlue = Color(0xFFA9C5E8);
  static const Color darkPeach = Color(0xFFE8B995);
  static const Color darkTextPrimary = Color(0xFFF1F2F7);
  static const Color darkAccent = Color(0xFFB9A6DD);

  // Dark supporting neutrals & semantics
  static const Color darkTextSecondary = Color(0xFFB2B8C9);
  static const Color darkBorder = Color(0xFF34394D);
  static const Color darkOnAccent = Color(0xFF171923);
  static const Color darkError = Color(0xFFF299A7);
  static const Color darkOnError = Color(0xFF171923);

  /// Soft light-mode background gradient (lavender → sky blue → mint).
  static const LinearGradient lightBackgroundGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Color(0xFFF4F1FA),
      Color(0xFFEDF1FA),
      Color(0xFFEBF4F0),
    ],
  );

  /// Soft dark-mode background gradient with calm midnight pastel depth.
  static const LinearGradient darkBackgroundGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Color(0xFF171923),
      Color(0xFF1D2030),
      Color(0xFF1A2229),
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
