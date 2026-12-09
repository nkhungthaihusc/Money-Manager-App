import 'package:flutter/material.dart';

class AppColorTokens {
  const AppColorTokens({
    required this.primary,
    required this.primaryContainer,
    required this.primaryFixed,
    required this.primaryFixedDim,
    required this.onPrimary,
    required this.onPrimaryFixed,
    required this.secondary,
    required this.secondaryContainer,
    required this.secondaryFixed,
    required this.secondaryFixedDim,
    required this.onSecondary,
    required this.onSecondaryFixed,
    required this.tertiary,
    required this.tertiaryContainer,
    required this.tertiaryFixed,
    required this.tertiaryFixedDim,
    required this.onTertiary,
    required this.onTertiaryFixed,
    required this.background,
    required this.surface,
    required this.surfaceBright,
    required this.surfaceDim,
    required this.surfaceContainerLowest,
    required this.surfaceContainerLow,
    required this.surfaceContainer,
    required this.surfaceContainerHigh,
    required this.surfaceContainerHighest,
    required this.onSurface,
    required this.onSurfaceVariant,
    required this.outline,
    required this.outlineVariant,
    required this.error,
    required this.errorContainer,
    required this.onError,
    required this.onErrorContainer,
  });

  final Color primary;
  final Color primaryContainer;
  final Color primaryFixed;
  final Color primaryFixedDim;
  final Color onPrimary;
  final Color onPrimaryFixed;

  final Color secondary;
  final Color secondaryContainer;
  final Color secondaryFixed;
  final Color secondaryFixedDim;
  final Color onSecondary;
  final Color onSecondaryFixed;

  final Color tertiary;
  final Color tertiaryContainer;
  final Color tertiaryFixed;
  final Color tertiaryFixedDim;
  final Color onTertiary;
  final Color onTertiaryFixed;

  final Color background;
  final Color surface;
  final Color surfaceBright;
  final Color surfaceDim;
  final Color surfaceContainerLowest;
  final Color surfaceContainerLow;
  final Color surfaceContainer;
  final Color surfaceContainerHigh;
  final Color surfaceContainerHighest;

  final Color onSurface;
  final Color onSurfaceVariant;
  final Color outline;
  final Color outlineVariant;

  final Color error;
  final Color errorContainer;
  final Color onError;
  final Color onErrorContainer;

  static const emeraldLight = AppColorTokens(
    primary: Color(0xFF005144),
    primaryContainer: Color(0xFF176B5B),
    primaryFixed: Color(0xFFA5F1DD),
    primaryFixedDim: Color(0xFF89D5C1),
    onPrimary: Color(0xFFFFFFFF),
    onPrimaryFixed: Color(0xFF00201A),
    secondary: Color(0xFFAA361E),
    secondaryContainer: Color(0xFFFF7355),
    secondaryFixed: Color(0xFFFFDAD3),
    secondaryFixedDim: Color(0xFFFFB4A4),
    onSecondary: Color(0xFFFFFFFF),
    onSecondaryFixed: Color(0xFF3E0500),
    tertiary: Color(0xFF005412),
    tertiaryContainer: Color(0xFF1D6E25),
    tertiaryFixed: Color(0xFFA3F69C),
    tertiaryFixedDim: Color(0xFF88D982),
    onTertiary: Color(0xFFFFFFFF),
    onTertiaryFixed: Color(0xFF002204),
    background: Color(0xFFE6FFF5),
    surface: Color(0xFFE6FFF5),
    surfaceBright: Color(0xFFE6FFF5),
    surfaceDim: Color(0xFFC7DFD6),
    surfaceContainerLowest: Color(0xFFFFFFFF),
    surfaceContainerLow: Color(0xFFE1F9F0),
    surfaceContainer: Color(0xFFDBF3EA),
    surfaceContainerHigh: Color(0xFFD5EEE4),
    surfaceContainerHighest: Color(0xFFD0E8DF),
    onSurface: Color(0xFF0A1F1A),
    onSurfaceVariant: Color(0xFF3F4945),
    outline: Color(0xFF6F7975),
    outlineVariant: Color(0xFFBEC9C4),
    error: Color(0xFFBA1A1A),
    errorContainer: Color(0xFFFFDAD6),
    onError: Color(0xFFFFFFFF),
    onErrorContainer: Color(0xFF93000A),
  );
}

/// Bảng màu động của ứng dụng Sổ Thu Chi (hỗ trợ đa chủ đề & Chế độ tối).
class AppColors {
  static AppColorTokens _current = AppColorTokens.emeraldLight;

  static void apply({
    required String paletteId,
    required Color primary,
    required Color primaryContainer,
    required Color lightBackground,
    required Color darkBackground,
    required bool darkMode,
  }) {
    if (!darkMode && paletteId == 'emerald') {
      _current = AppColorTokens.emeraldLight;
      return;
    }

    if (!darkMode) {
      _current = AppColorTokens(
        primary: primary,
        primaryContainer: primaryContainer,
        primaryFixed: Color.lerp(Colors.white, primary, 0.22)!,
        primaryFixedDim: Color.lerp(Colors.white, primary, 0.34)!,
        onPrimary: const Color(0xFFFFFFFF),
        onPrimaryFixed: Color.lerp(primary, Colors.black, 0.45)!,
        secondary: const Color(0xFFAA361E),
        secondaryContainer: const Color(0xFFFF7355),
        secondaryFixed: const Color(0xFFFFDAD3),
        secondaryFixedDim: const Color(0xFFFFB4A4),
        onSecondary: const Color(0xFFFFFFFF),
        onSecondaryFixed: const Color(0xFF3E0500),
        tertiary: const Color(0xFF005412),
        tertiaryContainer: const Color(0xFF1D6E25),
        tertiaryFixed: const Color(0xFFA3F69C),
        tertiaryFixedDim: const Color(0xFF88D982),
        onTertiary: const Color(0xFFFFFFFF),
        onTertiaryFixed: const Color(0xFF002204),
        background: lightBackground,
        surface: lightBackground,
        surfaceBright: lightBackground,
        surfaceDim: Color.lerp(lightBackground, primary, 0.14)!,
        surfaceContainerLowest: const Color(0xFFFFFFFF),
        surfaceContainerLow: Color.lerp(lightBackground, Colors.black, 0.02)!,
        surfaceContainer: Color.lerp(lightBackground, Colors.black, 0.045)!,
        surfaceContainerHigh: Color.lerp(lightBackground, Colors.black, 0.07)!,
        surfaceContainerHighest: Color.lerp(lightBackground, Colors.black, 0.095)!,
        onSurface: const Color(0xFF0E171D),
        onSurfaceVariant: const Color(0xFF425058),
        outline: const Color(0xFF6E7B83),
        outlineVariant: const Color(0xFFC1CCD3),
        error: const Color(0xFFBA1A1A),
        errorContainer: const Color(0xFFFFDAD6),
        onError: const Color(0xFFFFFFFF),
        onErrorContainer: const Color(0xFF93000A),
      );
      return;
    }

    // Giữ độ sáng đủ sâu (blend 0.16) để chữ trắng trên nền chính luôn đạt chuẩn WCAG AA >= 4.5:1.
    final darkPrimary = Color.lerp(primary, Colors.white, 0.16)!;
    final darkOnPrimary = _bestOnColor(darkPrimary);
    final darkContainer = Color.lerp(primaryContainer, Colors.white, 0.06)!;
    _current = AppColorTokens(
      primary: darkPrimary,
      primaryContainer: darkContainer,
      primaryFixed: Color.lerp(darkBackground, darkPrimary, 0.34)!,
      primaryFixedDim: Color.lerp(darkBackground, darkPrimary, 0.48)!,
      onPrimary: darkOnPrimary,
      onPrimaryFixed: const Color(0xFFEAF4F8),
      secondary: const Color(0xFFFF8A70),
      secondaryContainer: const Color(0xFFB33D24),
      secondaryFixed: const Color(0xFF42211C),
      secondaryFixedDim: const Color(0xFF5A2C24),
      onSecondary: const Color(0xFFFFFFFF),
      onSecondaryFixed: const Color(0xFFFFDAD3),
      tertiary: const Color(0xFF6EE787),
      tertiaryContainer: const Color(0xFF1D6E25),
      tertiaryFixed: const Color(0xFF183821),
      tertiaryFixedDim: const Color(0xFF214D2D),
      onTertiary: const Color(0xFFFFFFFF),
      onTertiaryFixed: const Color(0xFFC6FAC1),
      background: darkBackground,
      surface: darkBackground,
      surfaceBright: Color.lerp(darkBackground, Colors.white, 0.04)!,
      surfaceDim: Color.lerp(darkBackground, Colors.black, 0.15)!,
      surfaceContainerLowest: Color.lerp(darkBackground, Colors.white, 0.065)!,
      surfaceContainerLow: Color.lerp(darkBackground, Colors.white, 0.105)!,
      surfaceContainer: Color.lerp(darkBackground, Colors.white, 0.14)!,
      surfaceContainerHigh: Color.lerp(darkBackground, Colors.white, 0.175)!,
      surfaceContainerHighest: Color.lerp(darkBackground, Colors.white, 0.21)!,
      onSurface: const Color(0xFFEDF3F6),
      onSurfaceVariant: const Color(0xFFA7B6BF),
      outline: const Color(0xFF7B8B94),
      outlineVariant: const Color(0xFF34424A),
      error: const Color(0xFFFF897D),
      errorContainer: const Color(0xFF5C1B17),
      onError: const Color(0xFFFFFFFF),
      onErrorContainer: const Color(0xFFFFDAD6),
    );
  }

  static Color get primary => _current.primary;
  static Color get primaryContainer => _current.primaryContainer;
  static Color get primaryFixed => _current.primaryFixed;
  static Color get primaryFixedDim => _current.primaryFixedDim;
  static Color get onPrimary => _current.onPrimary;
  static Color get onPrimaryFixed => _current.onPrimaryFixed;

  static Color get secondary => _current.secondary;
  static Color get secondaryContainer => _current.secondaryContainer;
  static Color get secondaryFixed => _current.secondaryFixed;
  static Color get secondaryFixedDim => _current.secondaryFixedDim;
  static Color get onSecondary => _current.onSecondary;
  static Color get onSecondaryFixed => _current.onSecondaryFixed;

  static Color get tertiary => _current.tertiary;
  static Color get tertiaryContainer => _current.tertiaryContainer;
  static Color get tertiaryFixed => _current.tertiaryFixed;
  static Color get tertiaryFixedDim => _current.tertiaryFixedDim;
  static Color get onTertiary => _current.onTertiary;
  static Color get onTertiaryFixed => _current.onTertiaryFixed;

  static Color get background => _current.background;
  static Color get surface => _current.surface;
  static Color get surfaceBright => _current.surfaceBright;
  static Color get surfaceDim => _current.surfaceDim;
  static Color get surfaceContainerLowest => _current.surfaceContainerLowest;
  static Color get surfaceContainerLow => _current.surfaceContainerLow;
  static Color get surfaceContainer => _current.surfaceContainer;
  static Color get surfaceContainerHigh => _current.surfaceContainerHigh;
  static Color get surfaceContainerHighest => _current.surfaceContainerHighest;

  static Color get onSurface => _current.onSurface;
  static Color get onSurfaceVariant => _current.onSurfaceVariant;
  static Color get outline => _current.outline;
  static Color get outlineVariant => _current.outlineVariant;

  static Color get error => _current.error;
  static Color get errorContainer => _current.errorContainer;
  static Color get onError => _current.onError;
  static Color get onErrorContainer => _current.onErrorContainer;

  /// Chọn màu chữ trên [background] sao cho đạt độ tương phản >= 4.5:1 nếu có thể.
  static Color _bestOnColor(Color background) {
    final bgLum = background.computeLuminance();
    final whiteContrast = (1.0 + 0.05) / (bgLum + 0.05);
    if (whiteContrast >= 4.5) return const Color(0xFFFFFFFF);
    const darkInk = Color(0xFF141218);
    final darkContrast = (bgLum + 0.05) / (darkInk.computeLuminance() + 0.05);
    return darkContrast > whiteContrast ? darkInk : const Color(0xFFFFFFFF);
  }
}
