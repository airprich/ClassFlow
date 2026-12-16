import 'package:flutter/material.dart';
import '../models/theme_settings.dart';

class ThemePalette {
  const ThemePalette({
    required this.dark,
    required this.bg,
    required this.bgEnd,
    required this.surface,
    required this.surfaceSolid,
    required this.surfaceHi,
    required this.onBg,
    required this.muted,
    required this.accent,
    required this.lessonA,
    required this.lessonB,
    required this.breakA,
    required this.breakB,
    required this.beforeA,
    required this.beforeB,
    required this.idleA,
    required this.idleB,
  });

  final bool dark;
  final Color bg;
  final Color bgEnd;
  final Color surface;
  final Color surfaceSolid;
  final Color surfaceHi;
  final Color onBg;
  final Color muted;
  final Color accent;
  final Color lessonA;
  final Color lessonB;
  final Color breakA;
  final Color breakB;
  final Color beforeA;
  final Color beforeB;
  final Color idleA;
  final Color idleB;

  Color get borderSubtle =>
      dark ? Colors.white.withValues(alpha: 0.10) : Colors.black.withValues(alpha: 0.08);

  Color get inset =>
      dark ? Colors.white.withValues(alpha: 0.06) : Colors.black.withValues(alpha: 0.04);

  Color get accentFg =>
      accent.computeLuminance() > 0.42 ? const Color(0xFF09090D) : Colors.white;

  Color get readableAccent {
    if (dark) return accent;
    if (accent.computeLuminance() <= 0.35) return accent;
    final hsl = HSLColor.fromColor(accent);
    return hsl.withLightness((hsl.lightness * 0.58).clamp(0.18, 0.42)).toColor();
  }

  ThemePalette withAccent(Color custom) {
    return ThemePalette(
      dark: dark,
      bg: bg,
      bgEnd: bgEnd,
      surface: surface,
      surfaceSolid: surfaceSolid,
      surfaceHi: surfaceHi,
      onBg: onBg,
      muted: muted,
      accent: custom,
      lessonA: custom,
      lessonB: lessonB,
      breakA: breakA,
      breakB: breakB,
      beforeA: beforeA,
      beforeB: beforeB,
      idleA: idleA,
      idleB: idleB,
    );
  }
}

class ThemeInfo {
  const ThemeInfo(this.id, this.name, this.subtitle);
  final String id;
  final String name;
  final String subtitle;
}

const List<ThemeInfo> themeList = [
  ThemeInfo('midnight', 'Midnight', 'Глубокий тёмный'),
  ThemeInfo('glass', 'Glass', 'Воздушное стекло'),
  ThemeInfo('neon', 'Neon', 'Яркий неон'),
  ThemeInfo('cyber', 'Cyber', 'Матрица и моно'),
  ThemeInfo('minimal', 'Minimal', 'Чистый светлый'),
  ThemeInfo('liquid', 'Liquid', 'Северное сияние'),
  ThemeInfo('nature', 'Nature', 'Лесной изумруд'),
  ThemeInfo('newyear', 'Новогодняя', 'Ёлка, снег и огни'),
  ThemeInfo('custom', 'Custom', 'Своя палитра'),
];

class _BuiltinTheme {
  const _BuiltinTheme({
    required this.id,
    required this.palette,
    required this.shape,
    required this.defaultFont,
    required this.alpha,
    required this.bgStyle,
  });

  final String id;
  final ThemePalette palette;
  final CardShape shape;
  final ThemeFontChoice defaultFont;
  final double alpha;
  final BgStyle bgStyle;
}

const List<_BuiltinTheme> _builtins = [
  _BuiltinTheme(
    id: 'midnight',
    palette: ThemePalette(
      dark: true,
      bg: Color(0xFF09090F),
      bgEnd: Color(0xFF121220),
      surface: Color(0xFF141420),
      surfaceSolid: Color(0xFF141420),
      surfaceHi: Color(0xFF1E1E2E),
      onBg: Color(0xFFF4F4FA),
      muted: Color(0xFF9899AD),
      accent: Color(0xFF9B6DFF),
      lessonA: Color(0xFFDA6EFF),
      lessonB: Color(0xFF7C5CFF),
      breakA: Color(0xFF14B8A6),
      breakB: Color(0xFF22C55E),
      beforeA: Color(0xFFF59E0B),
      beforeB: Color(0xFFF97316),
      idleA: Color(0xFF475569),
      idleB: Color(0xFF1E293B),
    ),
    shape: CardShape.round,
    defaultFont: ThemeFontChoice.sans,
    alpha: 0.94,
    bgStyle: BgStyle.gradient,
  ),
  _BuiltinTheme(
    id: 'glass',
    palette: ThemePalette(
      dark: true,
      bg: Color(0xFF0B1626),
      bgEnd: Color(0xFF193C64),
      surface: Color(0xFFFFFFFF),
      surfaceSolid: Color(0xFF14263F),
      surfaceHi: Color(0xFFFFFFFF),
      onBg: Color(0xFFF3F8FF),
      muted: Color(0xFFA6BCD8),
      accent: Color(0xFF38BDF8),
      lessonA: Color(0xFF38BDF8),
      lessonB: Color(0xFF818CF8),
      breakA: Color(0xFF2DD4BF),
      breakB: Color(0xFF34D399),
      beforeA: Color(0xFFFBBF24),
      beforeB: Color(0xFFFB923C),
      idleA: Color(0xFF64748B),
      idleB: Color(0xFF334155),
    ),
    shape: CardShape.round,
    defaultFont: ThemeFontChoice.light,
    alpha: 0.14,
    bgStyle: BgStyle.aurora,
  ),
  _BuiltinTheme(
    id: 'neon',
    palette: ThemePalette(
      dark: true,
      bg: Color(0xFF06020F),
      bgEnd: Color(0xFF1A0536),
      surface: Color(0xFF150A2E),
      surfaceSolid: Color(0xFF150A2E),
      surfaceHi: Color(0xFF241247),
      onBg: Color(0xFFFDF4FF),
      muted: Color(0xFFB79AD6),
      accent: Color(0xFFFF2BD6),
      lessonA: Color(0xFFFF2BD6),
      lessonB: Color(0xFF7C3AED),
      breakA: Color(0xFF00F5D4),
      breakB: Color(0xFF00BBF9),
      beforeA: Color(0xFFFEE440),
      beforeB: Color(0xFFFF9E00),
      idleA: Color(0xFF3A2A5C),
      idleB: Color(0xFF1A1033),
    ),
    shape: CardShape.soft,
    defaultFont: ThemeFontChoice.condensed,
    alpha: 0.90,
    bgStyle: BgStyle.gradient,
  ),
  _BuiltinTheme(
    id: 'cyber',
    palette: ThemePalette(
      dark: true,
      bg: Color(0xFF020A09),
      bgEnd: Color(0xFF04201C),
      surface: Color(0xFF08201D),
      surfaceSolid: Color(0xFF08201D),
      surfaceHi: Color(0xFF0E332E),
      onBg: Color(0xFFD8FFF2),
      muted: Color(0xFF6FB5A2),
      accent: Color(0xFF00FF9C),
      lessonA: Color(0xFF00E5A8),
      lessonB: Color(0xFF0077FF),
      breakA: Color(0xFFA3E635),
      breakB: Color(0xFF22D3EE),
      beforeA: Color(0xFFFF3D71),
      beforeB: Color(0xFFFF8A00),
      idleA: Color(0xFF24413E),
      idleB: Color(0xFF0B1F1D),
    ),
    shape: CardShape.square,
    defaultFont: ThemeFontChoice.mono,
    alpha: 0.95,
    bgStyle: BgStyle.solid,
  ),
  _BuiltinTheme(
    id: 'minimal',
    palette: ThemePalette(
      dark: false,
      bg: Color(0xFFF3F5FA),
      bgEnd: Color(0xFFFFFFFF),
      surface: Color(0xFFFFFFFF),
      surfaceSolid: Color(0xFFFFFFFF),
      surfaceHi: Color(0xFFE8EBF4),
      onBg: Color(0xFF14172B),
      muted: Color(0xFF5A627E),
      accent: Color(0xFF4F46E5),
      lessonA: Color(0xFF4F46E5),
      lessonB: Color(0xFF7C3AED),
      breakA: Color(0xFF059669),
      breakB: Color(0xFF0D9488),
      beforeA: Color(0xFFD97706),
      beforeB: Color(0xFFEA580C),
      idleA: Color(0xFF64748B),
      idleB: Color(0xFF94A3B8),
    ),
    shape: CardShape.soft,
    defaultFont: ThemeFontChoice.sans,
    alpha: 1.0,
    bgStyle: BgStyle.solid,
  ),
  _BuiltinTheme(
    id: 'liquid',
    palette: ThemePalette(
      dark: true,
      bg: Color(0xFF070C1C),
      bgEnd: Color(0xFF0B1A3A),
      surface: Color(0xFF1A2548),
      surfaceSolid: Color(0xFF152042),
      surfaceHi: Color(0xFF26356B),
      onBg: Color(0xFFEFF6FF),
      muted: Color(0xFF93A5CE),
      accent: Color(0xFF38BDF8),
      lessonA: Color(0xFF06B6D4),
      lessonB: Color(0xFF8B5CF6),
      breakA: Color(0xFF34D399),
      breakB: Color(0xFF06B6D4),
      beforeA: Color(0xFFFB7185),
      beforeB: Color(0xFFF59E0B),
      idleA: Color(0xFF3B4A7A),
      idleB: Color(0xFF1B2547),
    ),
    shape: CardShape.pill,
    defaultFont: ThemeFontChoice.light,
    alpha: 0.72,
    bgStyle: BgStyle.aurora,
  ),
  _BuiltinTheme(
    id: 'nature',
    palette: ThemePalette(
      dark: true,
      bg: Color(0xFF0A1A11),
      bgEnd: Color(0xFF14392A),
      surface: Color(0xFF16291E),
      surfaceSolid: Color(0xFF16291E),
      surfaceHi: Color(0xFF21402E),
      onBg: Color(0xFFEAF5EC),
      muted: Color(0xFF8FB49B),
      accent: Color(0xFF4ADE80),
      lessonA: Color(0xFF16A34A),
      lessonB: Color(0xFF65A30D),
      breakA: Color(0xFF0EA5E9),
      breakB: Color(0xFF14B8A6),
      beforeA: Color(0xFFF59E0B),
      beforeB: Color(0xFFCA8A04),
      idleA: Color(0xFF3F5F4A),
      idleB: Color(0xFF1F3A2A),
    ),
    shape: CardShape.round,
    defaultFont: ThemeFontChoice.serif,
    alpha: 0.95,
    bgStyle: BgStyle.gradient,
  ),
  _BuiltinTheme(
    id: 'newyear',
    palette: ThemePalette(
      dark: true,
      bg: Color(0xFF061310),
      bgEnd: Color(0xFF10241E),
      surface: Color(0xFF0E201B),
      surfaceSolid: Color(0xFF0E201B),
      surfaceHi: Color(0xFF18332B),
      onBg: Color(0xFFF8FAFC),
      muted: Color(0xFF9EC2B5),
      accent: Color(0xFF10B981),
      lessonA: Color(0xFF10B981),
      lessonB: Color(0xFF047857),
      breakA: Color(0xFFEF4444),
      breakB: Color(0xFFF59E0B),
      beforeA: Color(0xFFFBBF24),
      beforeB: Color(0xFFEA580C),
      idleA: Color(0xFF26473D),
      idleB: Color(0xFF11241E),
    ),
    shape: CardShape.round,
    defaultFont: ThemeFontChoice.serif,
    alpha: 0.92,
    bgStyle: BgStyle.aurora,
  ),
];

ThemePalette customPalette(Color bg, Color accent, Color accent2) {
  final dark = bg.computeLuminance() < 0.5;
  final tint = dark ? Colors.white : Colors.black;
  final surface = Color.lerp(bg, tint, dark ? 0.08 : 0.04)!;
  return ThemePalette(
    dark: dark,
    bg: bg,
    bgEnd: Color.lerp(bg, accent, 0.16)!,
    surface: surface,
    surfaceSolid: surface,
    surfaceHi: Color.lerp(bg, tint, 0.14)!,
    onBg: dark ? const Color(0xFFF2F4FF) : const Color(0xFF14172B),
    muted: dark ? const Color(0xFF9AA3C0) : const Color(0xFF5A627E),
    accent: accent,
    lessonA: accent,
    lessonB: accent2,
    breakA: const Color(0xFF14B8A6),
    breakB: const Color(0xFF22C55E),
    beforeA: const Color(0xFFF59E0B),
    beforeB: const Color(0xFFF97316),
    idleA: const Color(0xFF475569),
    idleB: const Color(0xFF1E293B),
  );
}

ThemePalette paletteFor(String id, ThemeSettings s, {bool applyOverride = true}) {
  late ThemePalette pal;
  if (id == 'custom') {
    pal = customPalette(
      Color(s.customBg),
      Color(s.customAccent),
      Color(s.customAccent2),
    );
  } else {
    pal = _builtins.first.palette;
    for (final b in _builtins) {
      if (b.id == id) {
        pal = b.palette;
        break;
      }
    }
  }
  if (applyOverride && s.accentOverride != 0 && id != 'custom') {
    pal = pal.withAccent(Color(s.accentOverride));
  }
  return pal;
}

ThemeSettings applyThemePreset(ThemeSettings s, String id) {
  for (final b in _builtins) {
    if (b.id == id) {
      return s.copyWith(
        themeId: id,
        cardShape: b.shape,
        cardAlpha: b.alpha,
        bgStyle: b.bgStyle,
        accentOverride: 0,
      );
    }
  }
  return s.copyWith(themeId: 'custom', accentOverride: 0);
}

ThemeFontChoice effectiveFontChoice(ThemeSettings s) {
  if (s.font != ThemeFontChoice.asTheme) return s.font;
  for (final b in _builtins) {
    if (b.id == s.themeId) return b.defaultFont;
  }
  return ThemeFontChoice.sans;
}

String? fontFamilyFor(ThemeSettings s) {
  final choice = effectiveFontChoice(s);
  return switch (choice) {
    ThemeFontChoice.asTheme || ThemeFontChoice.sans => 'ClassFlowSans',
    ThemeFontChoice.condensed => 'ClassFlowCondensed',
    ThemeFontChoice.mono => 'ClassFlowMono',
    ThemeFontChoice.light => 'ClassFlowLight',
    ThemeFontChoice.serif => 'serif',
  };
}

class WidgetVisualSpec {
  const WidgetVisualSpec({
    required this.bgA,
    required this.bgB,
    required this.accent,
    required this.textColor,
    required this.mutedColor,
    required this.borderColor,
    required this.glow,
  });

  final Color bgA;
  final Color bgB;
  final Color accent;
  final Color textColor;
  final Color mutedColor;
  final Color borderColor;
  final bool glow;
}

WidgetVisualSpec specForWidget(ThemeSettings s, ThemePalette appPalette) {
  final basePal =
      s.widgetThemeId == 'app' ? appPalette : paletteFor(s.widgetThemeId, s);
  late WidgetVisualSpec spec;

  switch (s.widgetStyle) {
    case WidgetStyle.classic:
      final useGlass = s.widgetBg == WidgetBg.glass;
      final useSolid = s.widgetBg == WidgetBg.solid;
      spec = WidgetVisualSpec(
        bgA: useGlass
            ? basePal.surfaceSolid.withValues(alpha: 0.45)
            : basePal.surfaceSolid,
        bgB: useSolid
            ? basePal.surfaceSolid
            : (useGlass
                ? basePal.bgEnd.withValues(alpha: 0.40)
                : basePal.bgEnd),
        accent: basePal.accent,
        textColor: basePal.onBg,
        mutedColor: basePal.muted,
        borderColor: basePal.borderSubtle,
        glow: false,
      );
    case WidgetStyle.neon:
      spec = const WidgetVisualSpec(
        bgA: Color(0xFF0C051C),
        bgB: Color(0xFF1F0942),
        accent: Color(0xFFFF2BD6),
        textColor: Color(0xFFFDF4FF),
        mutedColor: Color(0xFFC4A7E7),
        borderColor: Color(0x88FF2BD6),
        glow: true,
      );
    case WidgetStyle.glass:
      spec = WidgetVisualSpec(
        bgA: const Color(0xFFFFFFFF).withValues(alpha: 0.22),
        bgB: const Color(0xFF93C5FD).withValues(alpha: 0.16),
        accent: const Color(0xFF7DD3FC),
        textColor: Colors.white,
        mutedColor: Colors.white70,
        borderColor: Colors.white.withValues(alpha: 0.35),
        glow: false,
      );
    case WidgetStyle.minimal:
      spec = const WidgetVisualSpec(
        bgA: Color(0xFFFFFFFF),
        bgB: Color(0xFFF1F5F9),
        accent: Color(0xFF4F46E5),
        textColor: Color(0xFF0F172A),
        mutedColor: Color(0xFF64748B),
        borderColor: Color(0xFFE2E8F0),
        glow: false,
      );
    case WidgetStyle.cyber:
      spec = const WidgetVisualSpec(
        bgA: Color(0xFF031210),
        bgB: Color(0xFF062924),
        accent: Color(0xFF00FF9C),
        textColor: Color(0xFFD8FFF2),
        mutedColor: Color(0xFF6FB5A2),
        borderColor: Color(0x8800FF9C),
        glow: true,
      );
    case WidgetStyle.nature:
      spec = const WidgetVisualSpec(
        bgA: Color(0xFF0E2317),
        bgB: Color(0xFF1A422B),
        accent: Color(0xFF4ADE80),
        textColor: Color(0xFFEAF5EC),
        mutedColor: Color(0xFF9BC2A8),
        borderColor: Color(0x554ADE80),
        glow: false,
      );
    case WidgetStyle.liquid:
      spec = const WidgetVisualSpec(
        bgA: Color(0xFF0B1536),
        bgB: Color(0xFF1E1B4B),
        accent: Color(0xFF38BDF8),
        textColor: Color(0xFFEFF6FF),
        mutedColor: Color(0xFF93A5CE),
        borderColor: Color(0x6638BDF8),
        glow: true,
      );
    case WidgetStyle.darkFantasy:
      spec = const WidgetVisualSpec(
        bgA: Color(0xFF160B18),
        bgB: Color(0xFF2B1224),
        accent: Color(0xFFF43F5E),
        textColor: Color(0xFFFDF2F8),
        mutedColor: Color(0xFFCBA6B7),
        borderColor: Color(0x66F43F5E),
        glow: true,
      );
    case WidgetStyle.retro:
      spec = const WidgetVisualSpec(
        bgA: Color(0xFF1F1638),
        bgB: Color(0xFF3A1C4A),
        accent: Color(0xFFFBBF24),
        textColor: Color(0xFFFFFBEB),
        mutedColor: Color(0xFFFDE68A),
        borderColor: Color(0x88FBBF24),
        glow: false,
      );
    case WidgetStyle.elegant:
      spec = const WidgetVisualSpec(
        bgA: Color(0xFF141416),
        bgB: Color(0xFF23201C),
        accent: Color(0xFFD4AF37),
        textColor: Color(0xFFFAF7F0),
        mutedColor: Color(0xFFB5ABA0),
        borderColor: Color(0x66D4AF37),
        glow: false,
      );
    case WidgetStyle.space:
      spec = const WidgetVisualSpec(
        bgA: Color(0xFF050816),
        bgB: Color(0xFF0F172A),
        accent: Color(0xFF818CF8),
        textColor: Color(0xFFF8FAFC),
        mutedColor: Color(0xFF94A3B8),
        borderColor: Color(0x66818CF8),
        glow: true,
      );
    case WidgetStyle.newYear:
      spec = const WidgetVisualSpec(
        bgA: Color(0xFF061511),
        bgB: Color(0xFF102A21),
        accent: Color(0xFFFBBF24),
        textColor: Color(0xFFF8FAFC),
        mutedColor: Color(0xFFA7C7BA),
        borderColor: Color(0x6610B981),
        glow: true,
      );
  }

  final customText = s.widgetTextColor != 0 ? Color(s.widgetTextColor) : null;
  return WidgetVisualSpec(
    bgA: spec.bgA.withValues(alpha: (spec.bgA.a * s.widgetAlpha).clamp(0.15, 1.0)),
    bgB: spec.bgB.withValues(alpha: (spec.bgB.a * s.widgetAlpha).clamp(0.15, 1.0)),
    accent: spec.accent,
    textColor: customText ?? spec.textColor,
    mutedColor: customText != null
        ? customText.withValues(alpha: 0.72)
        : spec.mutedColor,
    borderColor: spec.borderColor,
    glow: spec.glow,
  );
}
