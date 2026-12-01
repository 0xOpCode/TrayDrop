import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';

abstract final class AppColors {
  // Light ("Warm Paper")
  static const Color lightSurface = Color(0xFFFAF9F5);
  static const Color lightCard = Color(0xFFF0EEE6);
  static const Color lightCardWarm = Color(0xFFF5F4ED);
  static const Color lightSurfaceVariant = Color(0xFFEBDBBC);
  static const Color lightInk = Color(0xFF141413);
  static const Color lightMutedInk = Color(0xFF5E5D59);
  static const Color lightTertiaryInk = Color(0xFF87867F);
  static const Color lightOutline = Color(0xFFE5E2D7);
  static const Color lightOutlineStrong = Color(0xFFD8CFC0);
  static const Color lightAccent = Color(0xFFC97349);
  static const Color lightAccentDeep = Color(0xFFB85F36);

  // Dark ("Warm Charcoal Study")
  static const Color darkSurface = Color(0xFF141413);
  static const Color darkCard = Color(0xFF1C1B19);
  static const Color darkCardWarm = Color(0xFF181715);
  static const Color darkSurfaceVariant = Color(0xFF252420);
  static const Color darkInk = Color(0xFFFAF9F5);
  static const Color darkMutedInk = Color(0xFF9E9C94);
  static const Color darkTertiaryInk = Color(0xFF6E6C65);
  static const Color darkOutline = Color(0xFF2B2A26);
  static const Color darkOutlineStrong = Color(0xFF3D3B35);
  static const Color darkAccent = Color(0xFFD97757);
  static const Color darkAccentDeep = Color(0xFFE38A6D);

  // Semantic accents
  static const Color statusServing = Color(0xFF5E7245);
  static const Color statusServingDark = Color(0xFF788C5D);
  static const Color statusPaused = Color(0xFFB57A2E);
  static const Color statusError = Color(0xFFB24F70);
  static const Color statusErrorDark = Color(0xFFC46686);
}

@immutable
class AppSpacingTokens extends ThemeExtension<AppSpacingTokens> {
  const AppSpacingTokens({
    this.xs = 4,
    this.sm = 8,
    this.md = 16,
    this.lg = 24,
    this.xl = 32,
  });

  final double xs;
  final double sm;
  final double md;
  final double lg;
  final double xl;

  static AppSpacingTokens of(BuildContext context) {
    return Theme.of(context).extension<AppSpacingTokens>() ??
        const AppSpacingTokens();
  }

  @override
  AppSpacingTokens copyWith({
    double? xs,
    double? sm,
    double? md,
    double? lg,
    double? xl,
  }) {
    return AppSpacingTokens(
      xs: xs ?? this.xs,
      sm: sm ?? this.sm,
      md: md ?? this.md,
      lg: lg ?? this.lg,
      xl: xl ?? this.xl,
    );
  }

  @override
  AppSpacingTokens lerp(
    covariant ThemeExtension<AppSpacingTokens>? other,
    double t,
  ) {
    if (other is! AppSpacingTokens) {
      return this;
    }
    return AppSpacingTokens(
      xs: lerpDouble(xs, other.xs, t) ?? xs,
      sm: lerpDouble(sm, other.sm, t) ?? sm,
      md: lerpDouble(md, other.md, t) ?? md,
      lg: lerpDouble(lg, other.lg, t) ?? lg,
      xl: lerpDouble(xl, other.xl, t) ?? xl,
    );
  }
}

abstract final class AppTypography {
  static TextStyle displayTitle(Color color) {
    return TextStyle(
      fontFamily: 'Newsreader',
      fontSize: 34,
      fontWeight: FontWeight.w500,
      letterSpacing: -0.7,
      height: 1.1,
      color: color,
    );
  }

  static TextStyle cardTitle(Color color) {
    return TextStyle(
      fontFamily: 'Newsreader',
      fontSize: 18,
      fontWeight: FontWeight.w500,
      letterSpacing: -0.2,
      height: 1.25,
      color: color,
    );
  }

  static TextStyle monoEyebrow(Color color) {
    return TextStyle(
      fontFamily: 'JetBrainsMono',
      fontSize: 11.5,
      fontWeight: FontWeight.w500,
      letterSpacing: 1.1,
      height: 1.3,
      color: color,
    );
  }

  static TextStyle monoMeta(Color color) {
    return TextStyle(
      fontFamily: 'JetBrainsMono',
      fontSize: 13.5,
      fontWeight: FontWeight.w500,
      height: 1.35,
      color: color,
    );
  }

  static TextTheme textTheme(Color primary, Color secondary) {
    return TextTheme(
      displayLarge: TextStyle(
        fontFamily: 'Newsreader',
        fontSize: 34,
        fontWeight: FontWeight.w500,
        letterSpacing: -0.7,
        height: 1.1,
        color: primary,
      ),
      headlineMedium: TextStyle(
        fontFamily: 'Newsreader',
        fontSize: 24,
        fontWeight: FontWeight.w500,
        letterSpacing: -0.4,
        height: 1.2,
        color: primary,
      ),
      titleLarge: TextStyle(
        fontFamily: 'Newsreader',
        fontSize: 18,
        fontWeight: FontWeight.w500,
        letterSpacing: -0.2,
        height: 1.25,
        color: primary,
      ),
      titleMedium: TextStyle(
        fontFamily: 'PlusJakartaSans',
        fontSize: 16,
        fontWeight: FontWeight.w500,
        height: 1.35,
        color: primary,
      ),
      bodyLarge: TextStyle(
        fontFamily: 'PlusJakartaSans',
        fontSize: 15,
        fontWeight: FontWeight.w400,
        height: 1.45,
        color: primary,
      ),
      bodyMedium: TextStyle(
        fontFamily: 'PlusJakartaSans',
        fontSize: 14,
        fontWeight: FontWeight.w400,
        height: 1.45,
        color: secondary,
      ),
      labelLarge: TextStyle(
        fontFamily: 'PlusJakartaSans',
        fontSize: 14,
        fontWeight: FontWeight.w500,
        height: 1.3,
        color: primary,
      ),
      labelSmall: TextStyle(
        fontFamily: 'JetBrainsMono',
        fontSize: 11.5,
        fontWeight: FontWeight.w500,
        letterSpacing: 1.1,
        height: 1.3,
        color: secondary,
      ),
    );
  }
}

abstract final class AppTheme {
  static ThemeData light() {
    const ColorScheme colorScheme = ColorScheme.light(
      primary: AppColors.lightAccent,
      onPrimary: AppColors.lightSurface,
      secondary: AppColors.lightAccent,
      onSecondary: AppColors.lightSurface,
      error: AppColors.statusError,
      onError: AppColors.lightSurface,
      surface: AppColors.lightSurface,
      onSurface: AppColors.lightInk,
      onSurfaceVariant: AppColors.lightMutedInk,
      surfaceContainerLow: AppColors.lightCardWarm,
      surfaceContainer: AppColors.lightCard,
      surfaceContainerHigh: AppColors.lightSurfaceVariant,
      outline: AppColors.lightOutline,
      outlineVariant: AppColors.lightOutlineStrong,
    );

    return ThemeData(
      useMaterial3: true,
      fontFamily: 'PlusJakartaSans',
      splashFactory: NoSplash.splashFactory,
      splashColor: Colors.transparent,
      highlightColor: Colors.transparent,
      hoverColor: Colors.transparent,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: AppColors.lightSurface,
      textTheme: AppTypography.textTheme(
        AppColors.lightInk,
        AppColors.lightMutedInk,
      ),
      dividerColor: AppColors.lightOutline,
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.lightSurface,
        foregroundColor: AppColors.lightInk,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: AppColors.lightAccent,
        foregroundColor: AppColors.lightSurface,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.lightCard,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.lightOutline),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.lightOutline),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(
            color: AppColors.lightAccent,
            width: 1.5,
          ),
        ),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: AppColors.lightSurface,
        surfaceTintColor: Colors.transparent,
      ),
      extensions: const <ThemeExtension<dynamic>>[
        AppSpacingTokens(),
      ],
    );
  }

  static ThemeData dark() {
    const ColorScheme colorScheme = ColorScheme.dark(
      primary: AppColors.darkAccent,
      onPrimary: AppColors.darkSurface,
      secondary: AppColors.darkAccent,
      onSecondary: AppColors.darkSurface,
      error: AppColors.statusErrorDark,
      onError: AppColors.darkSurface,
      surface: AppColors.darkSurface,
      onSurface: AppColors.darkInk,
      onSurfaceVariant: AppColors.darkMutedInk,
      surfaceContainerLow: AppColors.darkCardWarm,
      surfaceContainer: AppColors.darkCard,
      surfaceContainerHigh: AppColors.darkSurfaceVariant,
      outline: AppColors.darkOutline,
      outlineVariant: AppColors.darkOutlineStrong,
    );

    return ThemeData(
      useMaterial3: true,
      fontFamily: 'PlusJakartaSans',
      splashFactory: NoSplash.splashFactory,
      splashColor: Colors.transparent,
      highlightColor: Colors.transparent,
      hoverColor: Colors.transparent,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: AppColors.darkSurface,
      textTheme: AppTypography.textTheme(
        AppColors.darkInk,
        AppColors.darkMutedInk,
      ),
      dividerColor: AppColors.darkOutline,
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.darkSurface,
        foregroundColor: AppColors.darkInk,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: AppColors.darkAccent,
        foregroundColor: AppColors.darkSurface,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.darkCard,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.darkOutline),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.darkOutline),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(
            color: AppColors.darkAccent,
            width: 1.5,
          ),
        ),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: AppColors.darkSurface,
        surfaceTintColor: Colors.transparent,
      ),
      extensions: const <ThemeExtension<dynamic>>[
        AppSpacingTokens(),
      ],
    );
  }
}
