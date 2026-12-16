import 'package:flutter/material.dart';
import '../models/classflow_models.dart';
import '../theme/palettes.dart';

const double kCardPadding = 16.0;

double textScaleFromSettings(AppSettings s) {
  switch (s.textSize) {
    case TextSizeOption.small:
      return 0.92;
    case TextSizeOption.normal:
      return 1.0;
    case TextSizeOption.large:
      return 1.12;
  }
}

ThemePalette activePalette(AppSettings s) {
  return paletteFor(s.themeSettings.themeId, s.themeSettings);
}

ThemeData buildAppTheme(AppSettings s) {
  final ts = s.themeSettings;
  final p = activePalette(s);
  final radius = ts.radiusValue(18);
  final fontFamily = fontFamilyFor(ts);
  final brightness = p.dark ? Brightness.dark : Brightness.light;
  final border = s.highContrast
      ? (p.dark
          ? Colors.white.withValues(alpha: 0.28)
          : Colors.black.withValues(alpha: 0.28))
      : p.borderSubtle;

  return ThemeData(
    useMaterial3: true,
    brightness: brightness,
    scaffoldBackgroundColor: Colors.transparent,
    fontFamily: fontFamily,
    colorScheme: ColorScheme(
      brightness: brightness,
      primary: p.accent,
      onPrimary: p.accentFg,
      secondary: p.lessonB,
      onSecondary: p.lessonB.computeLuminance() > 0.42
          ? const Color(0xFF09090D)
          : Colors.white,
      error: const Color(0xFFEF4444),
      onError: Colors.white,
      surface: p.surfaceSolid,
      onSurface: p.onBg,
    ),
    cardTheme: CardThemeData(
      color: p.surface.withValues(alpha: ts.cardAlpha),
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(radius),
        side: BorderSide(color: border),
      ),
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: Colors.transparent,
      foregroundColor: p.onBg,
      elevation: 0,
      scrolledUnderElevation: 0,
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: p.surfaceSolid.withValues(alpha: 0.96),
      indicatorColor: p.accent.withValues(alpha: p.dark ? 0.22 : 0.16),
      labelTextStyle: WidgetStateProperty.resolveWith((states) {
        final selected = states.contains(WidgetState.selected);
        return TextStyle(
          fontSize: 11,
          fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
          color: selected ? p.readableAccent : p.muted,
        );
      }),
      iconTheme: WidgetStateProperty.resolveWith((states) {
        final selected = states.contains(WidgetState.selected);
        return IconThemeData(
          size: 22,
          color: selected ? p.readableAccent : p.muted,
        );
      }),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: p.accent,
        foregroundColor: p.accentFg,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(ts.radiusValue(12)),
        ),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: p.onBg,
        side: BorderSide(color: border),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(ts.radiusValue(12)),
        ),
      ),
    ),
    dividerColor: border,
  );
}
