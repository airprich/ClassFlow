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
  serif('Серифный'),
  mono('Моно'),
  cursive('Рукописный');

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
  space('Space');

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
    this.cardAlpha = 0.94,
    this.bgStyle = BgStyle.gradient,
    this.animation = AnimMode.normal,
    this.customBg = 0xFF0F172A,
    this.customAccent = 0xFFF472B6,
    this.customAccent2 = 0xFF60A5FA,
    this.widgetThemeId = 'app',
    this.widgetBg = WidgetBg.gradient,
    this.widgetAlpha = 1.0,
    this.widgetCorner = CardShape.round,
    this.widgetTextScale = 1.0,
    this.widgetStyle = WidgetStyle.neon,
    this.widgetTextColor = 0,
  });

  final String themeId;
  final CardShape cardShape;
  final ThemeFontChoice font;
  final double cardAlpha;
  final BgStyle bgStyle;
  final AnimMode animation;
  final int customBg;
  final int customAccent;
  final int customAccent2;

  final String widgetThemeId;
  final WidgetBg widgetBg;
  final double widgetAlpha;
  final CardShape widgetCorner;
  final double widgetTextScale;
  final WidgetStyle widgetStyle;
  final int widgetTextColor;

  ThemeSettings copyWith({
    String? themeId,
    CardShape? cardShape,
    ThemeFontChoice? font,
    double? cardAlpha,
    BgStyle? bgStyle,
    AnimMode? animation,
    int? customBg,
    int? customAccent,
    int? customAccent2,
    String? widgetThemeId,
    WidgetBg? widgetBg,
    double? widgetAlpha,
    CardShape? widgetCorner,
    double? widgetTextScale,
    WidgetStyle? widgetStyle,
    int? widgetTextColor,
  }) {
    return ThemeSettings(
      themeId: themeId ?? this.themeId,
      cardShape: cardShape ?? this.cardShape,
      font: font ?? this.font,
      cardAlpha: cardAlpha ?? this.cardAlpha,
      bgStyle: bgStyle ?? this.bgStyle,
      animation: animation ?? this.animation,
      customBg: customBg ?? this.customBg,
      customAccent: customAccent ?? this.customAccent,
      customAccent2: customAccent2 ?? this.customAccent2,
      widgetThemeId: widgetThemeId ?? this.widgetThemeId,
      widgetBg: widgetBg ?? this.widgetBg,
      widgetAlpha: widgetAlpha ?? this.widgetAlpha,
      widgetCorner: widgetCorner ?? this.widgetCorner,
      widgetTextScale: widgetTextScale ?? this.widgetTextScale,
      widgetStyle: widgetStyle ?? this.widgetStyle,
      widgetTextColor: widgetTextColor ?? this.widgetTextColor,
    );
  }

  double radiusValue(double base) => base * cardShape.scale;

  Duration animDuration(int baseMs) =>
      Duration(milliseconds: (baseMs * animation.scale).round());

  Map<String, dynamic> toJson() => {
        'themeId': themeId,
        'cardShape': cardShape.name,
        'font': font.name,
        'cardAlpha': cardAlpha,
        'bgStyle': bgStyle.name,
        'animation': animation.name,
        'customBg': customBg,
        'customAccent': customAccent,
        'customAccent2': customAccent2,
        'widgetThemeId': widgetThemeId,
        'widgetBg': widgetBg.name,
        'widgetAlpha': widgetAlpha,
        'widgetCorner': widgetCorner.name,
        'widgetTextScale': widgetTextScale,
        'widgetStyle': widgetStyle.name,
        'widgetTextColor': widgetTextColor,
      };

  factory ThemeSettings.fromJson(Map<String, dynamic>? json) {
    const d = ThemeSettings();
    if (json == null) return d;
    return ThemeSettings(
      themeId: (json['themeId'] as String?) ?? d.themeId,
      cardShape: _enumByName(CardShape.values, json['cardShape'] as String?, d.cardShape),
      font: _enumByName(ThemeFontChoice.values, json['font'] as String?, d.font),
      cardAlpha: ((json['cardAlpha'] as num?)?.toDouble() ?? d.cardAlpha).clamp(0.12, 1.0),
      bgStyle: _enumByName(BgStyle.values, json['bgStyle'] as String?, d.bgStyle),
      animation: _enumByName(AnimMode.values, json['animation'] as String?, d.animation),
      customBg: (json['customBg'] as num?)?.toInt() ?? d.customBg,
      customAccent: (json['customAccent'] as num?)?.toInt() ?? d.customAccent,
      customAccent2: (json['customAccent2'] as num?)?.toInt() ?? d.customAccent2,
      widgetThemeId: (json['widgetThemeId'] as String?) ?? d.widgetThemeId,
      widgetBg: _enumByName(WidgetBg.values, json['widgetBg'] as String?, d.widgetBg),
      widgetAlpha: ((json['widgetAlpha'] as num?)?.toDouble() ?? d.widgetAlpha).clamp(0.15, 1.0),
      widgetCorner: _enumByName(CardShape.values, json['widgetCorner'] as String?, d.widgetCorner),
      widgetTextScale: ((json['widgetTextScale'] as num?)?.toDouble() ?? d.widgetTextScale).clamp(0.8, 1.3),
      widgetStyle: _enumByName(WidgetStyle.values, json['widgetStyle'] as String?, d.widgetStyle),
      widgetTextColor: (json['widgetTextColor'] as num?)?.toInt() ?? d.widgetTextColor,
    );
  }
}
