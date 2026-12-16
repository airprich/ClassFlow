import 'package:flutter/material.dart';
import '../models/classflow_models.dart';

class ClassFlowPalette {
  final Color bg;
  final Color surface;
  final Color surfaceElevated;
  final Color border;
  final Color textPrimary;
  final Color textSecondary;
  final Color accent;
  final Color accentFg;
  final Brightness brightness;

  const ClassFlowPalette({
    required this.bg,
    required this.surface,
    required this.surfaceElevated,
    required this.border,
    required this.textPrimary,
    required this.textSecondary,
    required this.accent,
    required this.accentFg,
    required this.brightness,
  });

  static Color parseHex(String hex) {
    final clean = hex.replaceAll('#', '').trim();
    if (clean.length == 6) {
      final val = int.tryParse('FF$clean', radix: 16);
      if (val != null) return Color(val);
    }
    return const Color(0xFFDA6EFF);
  }

  static Color contrastFg(Color c) {
    return c.computeLuminance() > 0.38 ? const Color(0xFF09090D) : Colors.white;
  }

  factory ClassFlowPalette.fromSettings(AppSettings s) {
    final accent = parseHex(s.accentColor);
    final accentFg = contrastFg(accent);
    switch (s.theme) {
      case ThemeModeOption.light:
        return ClassFlowPalette(
          bg: const Color(0xFFF5F6FA),
          surface: Colors.white,
          surfaceElevated: const Color(0xFFECEEF5),
          border: s.highContrast ? const Color(0xFF94A3B8) : const Color(0xFFE2E5F0),
          textPrimary: const Color(0xFF111216),
          textSecondary: s.highContrast ? const Color(0xFF334155) : const Color(0xFF5F6575),
          accent: accent,
          accentFg: accentFg,
          brightness: Brightness.light,
        );
      case ThemeModeOption.amoled:
        return ClassFlowPalette(
          bg: Colors.black,
          surface: const Color(0xFF0A0A0E),
          surfaceElevated: const Color(0xFF14141C),
          border: s.highContrast ? const Color(0xFF475569) : const Color(0xFF22222E),
          textPrimary: const Color(0xFFF4F4F8),
          textSecondary: s.highContrast ? const Color(0xFFCBD5E1) : const Color(0xFF9CA3AF),
          accent: accent,
          accentFg: accentFg,
          brightness: Brightness.dark,
        );
      case ThemeModeOption.dark:
        return ClassFlowPalette(
          bg: const Color(0xFF09090D),
          surface: const Color(0xFF12121A),
          surfaceElevated: const Color(0xFF1A1A24),
          border: s.highContrast ? const Color(0xFF475569) : const Color(0xFF252533),
          textPrimary: const Color(0xFFF4F4F8),
          textSecondary: s.highContrast ? const Color(0xFFCBD5E1) : const Color(0xFF9CA3AF),
          accent: accent,
          accentFg: accentFg,
          brightness: Brightness.dark,
        );
    }
  }
}

double cardRadiusFromSettings(AppSettings s) {
  switch (s.radiusStyle) {
    case RadiusStyle.sharp:
      return 6;
    case RadiusStyle.medium:
      return 16;
    case RadiusStyle.round:
      return 24;
  }
}

double controlRadiusFromSettings(AppSettings s) {
  switch (s.radiusStyle) {
    case RadiusStyle.sharp:
      return 4;
    case RadiusStyle.medium:
      return 12;
    case RadiusStyle.round:
      return 18;
  }
}

double cardPaddingFromSettings(AppSettings s) {
  switch (s.cardDensity) {
    case CardDensity.compact:
      return 12;
    case CardDensity.normal:
      return 16;
    case CardDensity.spacious:
      return 22;
  }
}

double textScaleFromSettings(AppSettings s) {
  switch (s.textSize) {
    case TextSizeOption.small:
      return 0.9;
    case TextSizeOption.normal:
      return 1.0;
    case TextSizeOption.large:
      return 1.12;
  }
}

ThemeData buildAppTheme(AppSettings s) {
  final p = ClassFlowPalette.fromSettings(s);
  final radius = cardRadiusFromSettings(s);
  final fontFamily = s.fontChoice == FontChoice.mono ? 'monospace' : null;

  return ThemeData(
    useMaterial3: true,
    brightness: p.brightness,
    scaffoldBackgroundColor: p.bg,
    fontFamily: fontFamily,
    colorScheme: ColorScheme(
      brightness: p.brightness,
      primary: p.accent,
      onPrimary: p.accentFg,
      secondary: p.accent,
      onSecondary: p.accentFg,
      error: const Color(0xFFEF4444),
      onError: Colors.white,
      surface: p.surface,
      onSurface: p.textPrimary,
    ),
    cardTheme: CardThemeData(
      color: p.surface,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(radius),
        side: BorderSide(color: p.border),
      ),
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: p.surface,
      foregroundColor: p.textPrimary,
      elevation: 0,
      scrolledUnderElevation: 0,
    ),
    dividerColor: p.border,
  );
}
