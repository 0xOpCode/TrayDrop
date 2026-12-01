import 'package:flutter/material.dart';

@immutable
class AppSpacingTokens extends ThemeExtension<AppSpacingTokens> {
  const AppSpacingTokens({required this.md});

  final double md;

  @override
  AppSpacingTokens copyWith({double? md}) {
    return AppSpacingTokens(md: md ?? this.md);
  }

  @override
  AppSpacingTokens lerp(
    covariant ThemeExtension<AppSpacingTokens>? other,
    double t,
  ) {
    if (other is! AppSpacingTokens) {
      return this;
    }
    return AppSpacingTokens(md: md + (other.md - md) * t);
  }
}

abstract final class AppTheme {
  static const Color _seedColor = Color(0xFF00897B);

  static ThemeData light() {
    return ThemeData(
      colorScheme: ColorScheme.fromSeed(
        seedColor: _seedColor,
        brightness: Brightness.light,
      ),
      useMaterial3: true,
      extensions: const <ThemeExtension<dynamic>>[
        AppSpacingTokens(md: 16),
      ],
    );
  }

  static ThemeData dark() {
    return ThemeData(
      colorScheme: ColorScheme.fromSeed(
        seedColor: _seedColor,
        brightness: Brightness.dark,
      ),
      useMaterial3: true,
      extensions: const <ThemeExtension<dynamic>>[
        AppSpacingTokens(md: 16),
      ],
    );
  }
}
