import 'package:flutter/material.dart';
import '../models/classflow_models.dart';
import '../models/theme_settings.dart';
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

ThemePalette activePalette(AppSettings s, {Brightness? platformBrightness}) {
  final ts = s.themeSettings;
  if (ts.followSystemTheme && platformBrightness != null) {
    if (platformBrightness == Brightness.light) {
      return paletteFor('minimal', ts);
    }
    if (ts.themeId == 'minimal') {
      return paletteFor('midnight', ts);
    }
  }
  return paletteFor(ts.themeId, ts);
}

ThemeData buildAppTheme(AppSettings s, {Brightness? platformBrightness}) {
  final ts = s.themeSettings;
  final p = activePalette(s, platformBrightness: platformBrightness);
  final radius = ts.radiusValue(18);
  final controlRadius = ts.radiusValue(12);
  final fontFamily = fontFamilyFor(ts);
  final brightness = p.dark ? Brightness.dark : Brightness.light;
  final border = s.highContrast
      ? (p.dark
          ? Colors.white.withValues(alpha: 0.28)
          : Colors.black.withValues(alpha: 0.28))
      : p.borderSubtle;

  final accent = p.accent;
  final accentFg = p.accentFg;
  final readableAccent = p.readableAccent;
  final containerBg = accent.withValues(alpha: p.dark ? 0.22 : 0.14);

  final scheme = ColorScheme(
    brightness: brightness,
    primary: accent,
    onPrimary: accentFg,
    primaryContainer: containerBg,
    onPrimaryContainer: p.onBg,
    secondary: accent,
    onSecondary: accentFg,
    secondaryContainer: containerBg,
    onSecondaryContainer: p.onBg,
    tertiary: accent,
    onTertiary: accentFg,
    tertiaryContainer: containerBg,
    onTertiaryContainer: p.onBg,
    error: const Color(0xFFEF4444),
    onError: Colors.white,
    surface: p.surfaceSolid,
    onSurface: p.onBg,
    surfaceContainerHighest: p.surfaceHi,
    onSurfaceVariant: p.muted,
    outline: border,
    outlineVariant: p.borderSubtle,
  );

  return ThemeData(
    useMaterial3: true,
    brightness: brightness,
    scaffoldBackgroundColor: Colors.transparent,
    fontFamily: fontFamily,
    colorScheme: scheme,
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
      indicatorColor: containerBg,
      labelTextStyle: WidgetStateProperty.resolveWith((states) {
        final selected = states.contains(WidgetState.selected);
        return TextStyle(
          fontSize: 11,
          fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
          color: selected ? readableAccent : p.muted,
        );
      }),
      iconTheme: WidgetStateProperty.resolveWith((states) {
        final selected = states.contains(WidgetState.selected);
        return IconThemeData(
          size: 22,
          color: selected ? readableAccent : p.muted,
        );
      }),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: p.inset,
      selectedColor: accent,
      secondarySelectedColor: accent,
      disabledColor: p.inset.withValues(alpha: 0.5),
      side: BorderSide(color: border),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(controlRadius),
      ),
      labelStyle: TextStyle(color: p.onBg, fontSize: 13, fontWeight: FontWeight.w500),
      secondaryLabelStyle: TextStyle(color: accentFg, fontSize: 13, fontWeight: FontWeight.w600),
      checkmarkColor: accentFg,
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) return accentFg;
        return p.muted;
      }),
      trackColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) return accent;
        return p.inset;
      }),
      trackOutlineColor: WidgetStateProperty.all(border),
    ),
    sliderTheme: SliderThemeData(
      activeTrackColor: accent,
      inactiveTrackColor: p.inset,
      thumbColor: accent,
      overlayColor: accent.withValues(alpha: 0.18),
      valueIndicatorColor: accent,
      valueIndicatorTextStyle: TextStyle(color: accentFg, fontWeight: FontWeight.w700),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: accent,
        foregroundColor: accentFg,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(controlRadius),
        ),
      ),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: p.surfaceHi,
        foregroundColor: p.onBg,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(controlRadius),
          side: BorderSide(color: border),
        ),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: readableAccent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(controlRadius),
        ),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: p.onBg,
        side: BorderSide(color: border),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(controlRadius),
        ),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: p.inset,
      labelStyle: TextStyle(color: p.muted),
      hintStyle: TextStyle(color: p.muted.withValues(alpha: 0.75)),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(controlRadius),
        borderSide: BorderSide(color: border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(controlRadius),
        borderSide: BorderSide(color: border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(controlRadius),
        borderSide: BorderSide(color: accent, width: 1.6),
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: p.surfaceSolid,
      titleTextStyle: TextStyle(
        color: p.onBg,
        fontSize: 18,
        fontWeight: FontWeight.w700,
      ),
      contentTextStyle: TextStyle(
        color: p.muted,
        fontSize: 14,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(radius),
        side: BorderSide(color: border),
      ),
    ),
    dividerColor: border,
  );
}
