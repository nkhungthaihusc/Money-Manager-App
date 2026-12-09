import 'package:flutter/material.dart';
import 'package:money_manager_app/shared/theme/app_colors.dart';

class ThemePaletteOption {
  const ThemePaletteOption({
    required this.id,
    required this.label,
    required this.primary,
    required this.primaryContainer,
    required this.lightBackground,
    required this.darkBackground,
  });

  final String id;
  final String label;
  final Color primary;
  final Color primaryContainer;
  final Color lightBackground;
  final Color darkBackground;
}

class AppTheme {
  static const List<ThemePaletteOption> palettes = [
    ThemePaletteOption(
      id: 'emerald',
      label: 'Xanh ngọc',
      primary: Color(0xFF005144),
      primaryContainer: Color(0xFF176B5B),
      lightBackground: Color(0xFFE6FFF5),
      darkBackground: Color(0xFF0F1815),
    ),
    ThemePaletteOption(
      id: 'ocean',
      label: 'Xanh dương',
      primary: Color(0xFF0B4F6C),
      primaryContainer: Color(0xFF1A6B8E),
      lightBackground: Color(0xFFEBF6FF),
      darkBackground: Color(0xFF0F161C),
    ),
    ThemePaletteOption(
      id: 'amber',
      label: 'Cam ấm',
      primary: Color(0xFF8C4A00),
      primaryContainer: Color(0xFFB36200),
      lightBackground: Color(0xFFFFF5E8),
      darkBackground: Color(0xFF19140F),
    ),
    ThemePaletteOption(
      id: 'rose',
      label: 'Hồng trầm',
      primary: Color(0xFF8B2252),
      primaryContainer: Color(0xFFB23A6F),
      lightBackground: Color(0xFFFFEFF5),
      darkBackground: Color(0xFF1A1116),
    ),
  ];

  static ThemePaletteOption paletteById(String id) {
    return palettes.firstWhere(
      (palette) => palette.id == id,
      orElse: () => palettes.first,
    );
  }

  static ThemeData get lightTheme => buildTheme();

  static void syncColors({
    String paletteId = 'emerald',
    bool darkMode = false,
  }) {
    final palette = paletteById(paletteId);
    AppColors.apply(
      paletteId: palette.id,
      primary: palette.primary,
      primaryContainer: palette.primaryContainer,
      lightBackground: palette.lightBackground,
      darkBackground: palette.darkBackground,
      darkMode: darkMode,
    );
  }

  static ThemeData buildTheme({
    String paletteId = 'emerald',
    bool darkMode = false,
  }) {
    const String fontFam = 'Be Vietnam Pro';
    syncColors(paletteId: paletteId, darkMode: darkMode);

    final brightness = darkMode ? Brightness.dark : Brightness.light;
    final primary = AppColors.primary;
    final foreground = AppColors.onSurface;
    final subtleForeground = AppColors.onSurfaceVariant;

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      fontFamily: fontFam,
      scaffoldBackgroundColor: AppColors.background,
      colorScheme: ColorScheme(
        brightness: brightness,
        primary: primary,
        onPrimary: AppColors.onPrimary,
        primaryContainer: AppColors.primaryContainer,
        onPrimaryContainer: AppColors.primaryFixed,
        secondary: AppColors.secondary,
        onSecondary: AppColors.onSecondary,
        secondaryContainer: AppColors.secondaryContainer,
        onSecondaryContainer: AppColors.onSecondaryFixed,
        tertiary: AppColors.tertiary,
        onTertiary: AppColors.onTertiary,
        tertiaryContainer: AppColors.tertiaryContainer,
        onTertiaryContainer: AppColors.onTertiaryFixed,
        error: AppColors.error,
        onError: AppColors.onError,
        errorContainer: AppColors.errorContainer,
        onErrorContainer: AppColors.onErrorContainer,
        surface: AppColors.surfaceContainerLowest,
        onSurface: foreground,
        onSurfaceVariant: subtleForeground,
        outline: AppColors.outline,
        outlineVariant: AppColors.outlineVariant,
      ),
      cardTheme: CardThemeData(
        color: AppColors.surfaceContainerLowest,
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: AppColors.surfaceContainerLowest,
        surfaceTintColor: Colors.transparent,
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: AppColors.surfaceContainerLowest,
        surfaceTintColor: Colors.transparent,
      ),
      chipTheme: ChipThemeData(
        backgroundColor: AppColors.surfaceContainerLow,
        selectedColor: primary,
        secondarySelectedColor: primary,
        checkmarkColor: AppColors.onPrimary,
        side: BorderSide(color: AppColors.outlineVariant),
        labelStyle: TextStyle(
          fontFamily: fontFam,
          fontSize: 13,
          fontWeight: FontWeight.w500,
          color: foreground,
        ),
        secondaryLabelStyle: TextStyle(
          fontFamily: fontFam,
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: AppColors.onPrimary,
        ),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          return states.contains(WidgetState.selected)
              ? AppColors.onPrimary
              : subtleForeground;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          return states.contains(WidgetState.selected)
              ? primary
              : AppColors.surfaceContainerHigh;
        }),
        trackOutlineColor: WidgetStateProperty.all(AppColors.outlineVariant),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: AppColors.surfaceContainerLowest,
        indicatorColor: primary.withValues(alpha: darkMode ? 0.28 : 0.14),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
        iconTheme: IconThemeData(color: foreground),
        titleTextStyle: TextStyle(
          fontFamily: fontFam,
          fontSize: 18,
          fontWeight: FontWeight.w600,
          color: foreground,
        ),
      ),
    );
  }
}
