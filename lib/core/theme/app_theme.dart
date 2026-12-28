import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';
import 'app_spacing.dart';
import 'app_typography.dart';

/// Builds Dude's Material 3 light and dark [ThemeData] objects.
///
/// Centralizing component themes here means buttons, inputs, cards, and app
/// bars automatically inherit consistent styling across the whole app.
abstract final class AppTheme {
  static ThemeData get lightTheme => _buildTheme(
    brightness: Brightness.light,
    background: AppColors.lightBackground,
    surface: AppColors.lightSurface,
    primary: AppColors.lightAccent,
    onPrimary: AppColors.lightOnAccent,
    primaryText: AppColors.lightTextPrimary,
    secondaryText: AppColors.lightTextSecondary,
    border: AppColors.lightBorder,
    error: AppColors.lightError,
    onError: AppColors.lightOnError,
    dudeColors: DudeColors.light,
  );

  static ThemeData get darkTheme => _buildTheme(
    brightness: Brightness.dark,
    background: AppColors.darkBackground,
    surface: AppColors.darkSurface,
    primary: AppColors.darkAccent,
    onPrimary: AppColors.darkOnAccent,
    primaryText: AppColors.darkTextPrimary,
    secondaryText: AppColors.darkTextSecondary,
    border: AppColors.darkBorder,
    error: AppColors.darkError,
    onError: AppColors.darkOnError,
    dudeColors: DudeColors.dark,
  );

  static ThemeData _buildTheme({
    required Brightness brightness,
    required Color background,
    required Color surface,
    required Color primary,
    required Color onPrimary,
    required Color primaryText,
    required Color secondaryText,
    required Color border,
    required Color error,
    required Color onError,
    required DudeColors dudeColors,
  }) {
    final textTheme = AppTypography.buildTextTheme(
      primaryColor: primaryText,
      secondaryColor: secondaryText,
    );

    final colorScheme = ColorScheme(
      brightness: brightness,
      primary: primary,
      onPrimary: onPrimary,
      primaryContainer: brightness == Brightness.light
          ? dudeColors.lavender
          : const Color(0xFF332D47),
      onPrimaryContainer: primaryText,
      secondary: brightness == Brightness.light
          ? const Color(0xFF4F8270)
          : dudeColors.mint,
      onSecondary: onPrimary,
      secondaryContainer: brightness == Brightness.light
          ? dudeColors.mint
          : const Color(0xFF253831),
      onSecondaryContainer: primaryText,
      tertiary: brightness == Brightness.light
          ? const Color(0xFF567AA6)
          : dudeColors.skyBlue,
      onTertiary: onPrimary,
      tertiaryContainer: brightness == Brightness.light
          ? dudeColors.skyBlue
          : const Color(0xFF243242),
      onTertiaryContainer: primaryText,
      error: error,
      onError: onError,
      surface: surface,
      onSurface: primaryText,
      onSurfaceVariant: secondaryText,
      outline: border,
      outlineVariant: border.withValues(alpha: 0.6),
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: background,
      textTheme: textTheme,
      extensions: [dudeColors],
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        foregroundColor: primaryText,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: textTheme.titleLarge,
      ),
      cardTheme: CardThemeData(
        color: surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: AppSpacing.cardBorderRadius,
          side: BorderSide(color: border, width: 1),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          elevation: 0,
          backgroundColor: primary,
          foregroundColor: onPrimary,
          disabledBackgroundColor: border,
          disabledForegroundColor: secondaryText,
          minimumSize: const Size(0, AppSpacing.buttonHeight),
          padding: AppSpacing.buttonPadding,
          shape: const RoundedRectangleBorder(
            borderRadius: AppSpacing.buttonBorderRadius,
          ),
          textStyle: textTheme.labelLarge,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(0, 46),
          padding: AppSpacing.buttonPadding,
          shape: const RoundedRectangleBorder(
            borderRadius: AppSpacing.buttonBorderRadius,
          ),
          textStyle: textTheme.labelLarge,
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: brightness == Brightness.light ? primary : primaryText,
        foregroundColor: brightness == Brightness.light
            ? onPrimary
            : background,
        elevation: 3,
        highlightElevation: 1,
        shape: const StadiumBorder(),
        extendedTextStyle: textTheme.labelLarge,
      ),
      chipTheme: ChipThemeData(
        showCheckmark: false,
        side: BorderSide.none,
        shape: const StadiumBorder(),
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
        color: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? primaryText
              : Color.alphaBlend(primaryText.withValues(alpha: 0.07), surface),
        ),
        labelStyle: textTheme.labelLarge?.copyWith(
          fontSize: 13.5,
          color: WidgetStateColor.resolveWith(
            (states) => states.contains(WidgetState.selected)
                ? background
                : primaryText,
          ),
        ),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: SegmentedButton.styleFrom(
          backgroundColor: surface,
          foregroundColor: secondaryText,
          selectedBackgroundColor: brightness == Brightness.light
              ? colorScheme.primaryContainer
              : primary,
          selectedForegroundColor: brightness == Brightness.light
              ? primaryText
              : onPrimary,
          side: BorderSide(color: border),
          minimumSize: const Size(0, 52),
          textStyle: textTheme.labelLarge,
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: surface,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: textTheme.headlineMedium,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(32)),
        ),
      ),
      listTileTheme: ListTileThemeData(
        titleTextStyle: textTheme.titleSmall,
        subtitleTextStyle: textTheme.bodySmall,
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: primary,
          disabledForegroundColor: secondaryText,
          minimumSize: const Size(0, AppSpacing.buttonHeight),
          padding: AppSpacing.buttonPadding,
          side: BorderSide(color: border, width: 1.2),
          shape: const RoundedRectangleBorder(
            borderRadius: AppSpacing.buttonBorderRadius,
          ),
          textStyle: textTheme.labelLarge,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: primary,
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.sm,
            vertical: AppSpacing.xs,
          ),
          shape: const RoundedRectangleBorder(
            borderRadius: AppSpacing.buttonBorderRadius,
          ),
          textStyle: textTheme.labelLarge,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surface,
        contentPadding: AppSpacing.inputPadding,
        labelStyle: textTheme.bodyMedium?.copyWith(color: secondaryText),
        floatingLabelStyle: textTheme.labelMedium?.copyWith(color: primary),
        hintStyle: textTheme.bodyMedium?.copyWith(
          color: secondaryText.withValues(alpha: 0.8),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: AppSpacing.inputBorderRadius,
          borderSide: BorderSide(color: border, width: 1),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: AppSpacing.inputBorderRadius,
          borderSide: BorderSide(color: primary, width: 1.5),
        ),
        disabledBorder: OutlineInputBorder(
          borderRadius: AppSpacing.inputBorderRadius,
          borderSide: BorderSide(
            color: border.withValues(alpha: 0.5),
            width: 1,
          ),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: AppSpacing.inputBorderRadius,
          borderSide: BorderSide(color: error, width: 1.2),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: AppSpacing.inputBorderRadius,
          borderSide: BorderSide(color: error, width: 1.5),
        ),
      ),
      dividerTheme: DividerThemeData(
        color: border,
        thickness: 1,
        space: AppSpacing.lg,
      ),
      iconTheme: IconThemeData(color: primaryText, size: 22),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: primaryText,
        contentTextStyle: textTheme.bodyMedium?.copyWith(color: surface),
        shape: const RoundedRectangleBorder(
          borderRadius: AppSpacing.buttonBorderRadius,
        ),
      ),
    );
  }
}
