enum CardShape {
  square('Квадрат', 0.25, 6),
  soft('Мягкие', 0.65, 14),
  round('Круглые', 1.0, 24),
  pill('Капсулы', 1.45, 34);

  const CardShape(this.label, this.scale, this.widgetRadius);
  final String label;
  final double scale;
  final double widgetRadius;
}

enum ThemeFontChoice {
  sans('Обычный'),
  condensed('Компактный'),
  mono('Моно'),
  light('Лёгкий'),
  serif('Серифный'),
  custom('Свой (.ttf / .otf)');

  const ThemeFontChoice(this.label);
  final String label;
}

enum BgStyle {
  solid('Цвет'),
  gradient('Градиент'),
  aurora('Сияние');

  const BgStyle(this.label);
  final String label;
}

enum AnimMode {
  off('Выкл', 0.0),
  normal('Обычные', 1.0),
  slow('Плавные', 1.7);

  const AnimMode(this.label, this.scale);
  final String label;
  final double scale;
}

enum WidgetBg {
  gradient('Градиент'),
  solid('Цвет'),
  glass('Стекло');

  const WidgetBg(this.label);
  final String label;
}

enum WidgetStyle {
  classic('Классика'),
  neon('Neon'),
  glass('Glass'),
  minimal('Minimal'),
  cyber('Cyber'),
  nature('Nature'),
  liquid('Liquid'),
  darkFantasy('Dark Fantasy'),
  retro('Retro'),
  elegant('Elegant'),
  space('Space'),
  newYear('Новогодняя');

  const WidgetStyle(this.label);
  final String label;
}

T _enumByName<T extends Enum>(List<T> values, String? name, T fallback) {
  if (name == null) return fallback;
  for (final v in values) {
    if (v.name == name) return v;
  }
  return fallback;
}

class ThemeSettings {
  const ThemeSettings({
    this.themeId = 'midnight',
    this.cardShape = CardShape.round,
    this.font = ThemeFontChoice.sans,
    this.customFontPath = '',
    this.customFontName = '',
    this.cardAlpha = 0.94,
    this.bgStyle = BgStyle.gradient,
    this.animation = AnimMode.normal,
    this.accentOverride = 0,
    this.followSystemTheme = false,
    this.customBg = 0xFF0F172A,
    this.customAccent = 0xFFF472B6,
    this.customAccent2 = 0xFF60A5FA,
    this.newYearSnow = true,
    this.newYearGarland = true,
    this.widgetThemeId = 'app',
    this.widgetBg = WidgetBg.gradient,
    this.widgetAlpha = 1.0,
    this.widgetCorner = CardShape.round,
    this.widgetTextScale = 1.0,
    this.widgetStyle = WidgetStyle.neon,
    this.widgetTextColor = 0,
    this.widgetShowRoom = true,
    this.widgetShowNext = true,
    this.widgetShowProgress = true,
  });

  final String themeId;
  final CardShape cardShape;
  final ThemeFontChoice font;
  final String customFontPath;
  final String customFontName;
  final double cardAlpha;
  final BgStyle bgStyle;
  final AnimMode animation;
  final int accentOverride; // 0 = по умолчанию темы
  final bool followSystemTheme;
  final int customBg;
  final int customAccent;
  final int customAccent2;
  final bool newYearSnow;
  final bool newYearGarland;

  final String widgetThemeId;
  final WidgetBg widgetBg;
  final double widgetAlpha;
  final CardShape widgetCorner;
  final double widgetTextScale;
  final WidgetStyle widgetStyle;
  final int widgetTextColor;
  final bool widgetShowRoom;
  final bool widgetShowNext;
  final bool widgetShowProgress;

  ThemeSettings copyWith({
    String? themeId,
    CardShape? cardShape,
    ThemeFontChoice? font,
    String? customFontPath,
    String? customFontName,
    double? cardAlpha,
    BgStyle? bgStyle,
    AnimMode? animation,
    int? accentOverride,
    bool? followSystemTheme,
    int? customBg,
    int? customAccent,
    int? customAccent2,
    bool? newYearSnow,
    bool? newYearGarland,
    String? widgetThemeId,
    WidgetBg? widgetBg,
    double? widgetAlpha,
    CardShape? widgetCorner,
    double? widgetTextScale,
    WidgetStyle? widgetStyle,
    int? widgetTextColor,
    bool? widgetShowRoom,
    bool? widgetShowNext,
    bool? widgetShowProgress,
  }) {
    return ThemeSettings(
      themeId: themeId ?? this.themeId,
      cardShape: cardShape ?? this.cardShape,
      font: font ?? this.font,
      customFontPath: customFontPath ?? this.customFontPath,
      customFontName: customFontName ?? this.customFontName,
      cardAlpha: cardAlpha ?? this.cardAlpha,
      bgStyle: bgStyle ?? this.bgStyle,
      animation: animation ?? this.animation,
      accentOverride: accentOverride ?? this.accentOverride,
      followSystemTheme: followSystemTheme ?? this.followSystemTheme,
      customBg: customBg ?? this.customBg,
      customAccent: customAccent ?? this.customAccent,
      customAccent2: customAccent2 ?? this.customAccent2,
      newYearSnow: newYearSnow ?? this.newYearSnow,
      newYearGarland: newYearGarland ?? this.newYearGarland,
      widgetThemeId: widgetThemeId ?? this.widgetThemeId,
      widgetBg: widgetBg ?? this.widgetBg,
      widgetAlpha: widgetAlpha ?? this.widgetAlpha,
      widgetCorner: widgetCorner ?? this.widgetCorner,
      widgetTextScale: widgetTextScale ?? this.widgetTextScale,
      widgetStyle: widgetStyle ?? this.widgetStyle,
      widgetTextColor: widgetTextColor ?? this.widgetTextColor,
      widgetShowRoom: widgetShowRoom ?? this.widgetShowRoom,
      widgetShowNext: widgetShowNext ?? this.widgetShowNext,
      widgetShowProgress: widgetShowProgress ?? this.widgetShowProgress,
    );
  }

  double radiusValue(double base) => base * cardShape.scale;

  Duration animDuration(int baseMs) =>
      Duration(milliseconds: (baseMs * animation.scale).round());

  Map<String, dynamic> toJson() => {
        'themeId': themeId,
        'cardShape': cardShape.name,
        'font': font.name,
        'customFontPath': customFontPath,
        'customFontName': customFontName,
        'cardAlpha': cardAlpha,
        'bgStyle': bgStyle.name,
        'animation': animation.name,
        'accentOverride': accentOverride,
        'followSystemTheme': followSystemTheme,
        'customBg': customBg,
        'customAccent': customAccent,
        'customAccent2': customAccent2,
        'newYearSnow': newYearSnow,
        'newYearGarland': newYearGarland,
        'widgetThemeId': widgetThemeId,
        'widgetBg': widgetBg.name,
        'widgetAlpha': widgetAlpha,
        'widgetCorner': widgetCorner.name,
        'widgetTextScale': widgetTextScale,
        'widgetStyle': widgetStyle.name,
        'widgetTextColor': widgetTextColor,
        'widgetShowRoom': widgetShowRoom,
        'widgetShowNext': widgetShowNext,
        'widgetShowProgress': widgetShowProgress,
      };

  factory ThemeSettings.fromJson(Map<String, dynamic>? json) {
    const d = ThemeSettings();
    if (json == null) return d;
    return ThemeSettings(
      themeId: (json['themeId'] as String?) ?? d.themeId,
      cardShape: _enumByName(CardShape.values, json['cardShape'] as String?, d.cardShape),
      font: _enumByName(ThemeFontChoice.values, json['font'] as String?, d.font),
      customFontPath: (json['customFontPath'] as String?) ?? d.customFontPath,
      customFontName: (json['customFontName'] as String?) ?? d.customFontName,
      cardAlpha: ((json['cardAlpha'] as num?)?.toDouble() ?? d.cardAlpha).clamp(0.12, 1.0),
      bgStyle: _enumByName(BgStyle.values, json['bgStyle'] as String?, d.bgStyle),
      animation: _enumByName(AnimMode.values, json['animation'] as String?, d.animation),
      accentOverride: (json['accentOverride'] as num?)?.toInt() ?? d.accentOverride,
      followSystemTheme: json['followSystemTheme'] as bool? ?? d.followSystemTheme,
      customBg: (json['customBg'] as num?)?.toInt() ?? d.customBg,
      customAccent: (json['customAccent'] as num?)?.toInt() ?? d.customAccent,
      customAccent2: (json['customAccent2'] as num?)?.toInt() ?? d.customAccent2,
      newYearSnow: json['newYearSnow'] as bool? ?? d.newYearSnow,
      newYearGarland: json['newYearGarland'] as bool? ?? d.newYearGarland,
      widgetThemeId: (json['widgetThemeId'] as String?) ?? d.widgetThemeId,
      widgetBg: _enumByName(WidgetBg.values, json['widgetBg'] as String?, d.widgetBg),
      widgetAlpha: ((json['widgetAlpha'] as num?)?.toDouble() ?? d.widgetAlpha).clamp(0.15, 1.0),
      widgetCorner: _enumByName(CardShape.values, json['widgetCorner'] as String?, d.widgetCorner),
      widgetTextScale: ((json['widgetTextScale'] as num?)?.toDouble() ?? d.widgetTextScale).clamp(0.8, 1.3),
      widgetStyle: _enumByName(WidgetStyle.values, json['widgetStyle'] as String?, d.widgetStyle),
      widgetTextColor: (json['widgetTextColor'] as num?)?.toInt() ?? d.widgetTextColor,
      widgetShowRoom: json['widgetShowRoom'] as bool? ?? d.widgetShowRoom,
      widgetShowNext: json['widgetShowNext'] as bool? ?? d.widgetShowNext,
      widgetShowProgress: json['widgetShowProgress'] as bool? ?? d.widgetShowProgress,
    );
  }
}
