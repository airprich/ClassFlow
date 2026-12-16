import 'package:flutter/material.dart';
import '../models/classflow_models.dart';
import '../models/theme_settings.dart';
import '../theme/palettes.dart';
import '../utils/app_l10n.dart';
import '../utils/theme_helper.dart';
import '../widgets/glass_card.dart';
import '../widgets/pill_selector.dart';
import '../widgets/themed_background.dart';

class ThemesScreen extends StatelessWidget {
  const ThemesScreen({
    super.key,
    required this.settings,
    required this.onUpdateTheme,
    required this.onUpdateSettings,
  });

  final AppSettings settings;
  final ValueChanged<ThemeSettings> onUpdateTheme;
  final ValueChanged<AppSettings> onUpdateSettings;

  static const List<int> _accentSwatches = [
    0, // Как в теме
    0xFF7C5CFF,
    0xFF2E7BFF,
    0xFF06B6D4,
    0xFF10B981,
    0xFFF59E0B,
    0xFFEF4444,
    0xFFEC4899,
    0xFFDA6EFF,
  ];

  static const List<int> _bgSwatches = [
    0xFF080C1A,
    0xFF0F172A,
    0xFF111111,
    0xFF0A1A11,
    0xFF1A0B2E,
    0xFF1F1209,
    0xFF2B2B2B,
    0xFFF6F7FB,
    0xFFFFF7ED,
    0xFFEFF6FF,
    0xFFF0FDF4,
    0xFFFFFFFF,
  ];

  @override
  Widget build(BuildContext context) {
    final s = settings.themeSettings;
    final l = settings.l10n;
    final pal = activePalette(settings,
        platformBrightness: MediaQuery.platformBrightnessOf(context));

    return ThemedBackground(
      settings: s,
      palette: pal,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          title: Text(l.t('Темы и оформление', 'Themes & Appearance')),
        ),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          children: [
            _LiveThemePreview(settings: s, palette: pal, l: l),
            const SizedBox(height: 16),
            Text(
              l.t('Готовые палитры', 'Color Palettes'),
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: pal.onBg,
              ),
            ),
            const SizedBox(height: 10),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                childAspectRatio: 2.0,
              ),
              itemCount: themeList.length,
              itemBuilder: (context, i) {
                final info = themeList[i];
                final p = paletteFor(info.id, s, applyOverride: false);
                final selected = s.themeId == info.id;
                return InkWell(
                  borderRadius: BorderRadius.circular(s.radiusValue(16)),
                  onTap: () => onUpdateTheme(applyThemePreset(s, info.id)),
                  child: AnimatedContainer(
                    duration: s.animDuration(200),
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    decoration: BoxDecoration(
                      color: p.bg,
                      borderRadius: BorderRadius.circular(s.radiusValue(16)),
                      border: Border.all(
                        color: selected ? p.accent : p.borderSubtle,
                        width: selected ? 2 : 1,
                      ),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                info.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  color: p.onBg,
                                ),
                              ),
                              Text(
                                info.subtitle,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(fontSize: 11, color: p.muted),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 4),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            _dot(p.accent),
                            const SizedBox(width: 4),
                            _dot(p.breakA),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
            if (s.themeId == 'newyear') ...[
              const SizedBox(height: 16),
              GlassCard(
                settings: s,
                palette: pal,
                padding: const EdgeInsets.all(kCardPadding),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l.t('Новогодний декор', 'New Year Decor'),
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: pal.onBg,
                      ),
                    ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(l.t('Падающий снег', 'Falling snow'),
                          style: TextStyle(color: pal.onBg)),
                      value: s.newYearSnow,
                      onChanged: (v) =>
                          onUpdateTheme(s.copyWith(newYearSnow: v)),
                    ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(l.t('Новогодняя гирлянда', 'Holiday garland'),
                          style: TextStyle(color: pal.onBg)),
                      value: s.newYearGarland,
                      onChanged: (v) =>
                          onUpdateTheme(s.copyWith(newYearGarland: v)),
                    ),
                  ],
                ),
              ),
            ],
            if (s.themeId == 'custom') ...[
              const SizedBox(height: 16),
              GlassCard(
                settings: s,
                palette: pal,
                padding: const EdgeInsets.all(kCardPadding),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l.t('Свои цвета (Custom)', 'Custom Colors'),
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: pal.onBg,
                      ),
                    ),
                    const SizedBox(height: 12),
                    _SwatchRow(
                      label: l.t('Фон', 'Background'),
                      colors: _bgSwatches,
                      selected: s.customBg,
                      palette: pal,
                      onSelect: (c) => onUpdateTheme(s.copyWith(customBg: c)),
                    ),
                    const SizedBox(height: 10),
                    _SwatchRow(
                      label: l.t('Акцент 1', 'Accent 1'),
                      colors: _accentSwatches.where((c) => c != 0).toList(),
                      selected: s.customAccent,
                      palette: pal,
                      onSelect: (c) =>
                          onUpdateTheme(s.copyWith(customAccent: c)),
                    ),
                    const SizedBox(height: 10),
                    _SwatchRow(
                      label: l.t('Акцент 2', 'Accent 2'),
                      colors: _accentSwatches.where((c) => c != 0).toList(),
                      selected: s.customAccent2,
                      palette: pal,
                      onSelect: (c) =>
                          onUpdateTheme(s.copyWith(customAccent2: c)),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 16),
            GlassCard(
              settings: s,
              palette: pal,
              padding: const EdgeInsets.all(kCardPadding),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (s.themeId != 'custom') ...[
                    _label(pal, l.t('Акцентный цвет', 'Accent color')),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        ..._accentSwatches.map((c) {
                          final sel = s.accentOverride == c;
                          return GestureDetector(
                            onTap: () =>
                                onUpdateTheme(s.copyWith(accentOverride: c)),
                            child: Container(
                              width: 30,
                              height: 30,
                              decoration: BoxDecoration(
                                color: c == 0 ? pal.inset : Color(c),
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: sel ? pal.accent : pal.borderSubtle,
                                  width: sel ? 2.5 : 1,
                                ),
                              ),
                              child: c == 0
                                  ? Icon(Icons.auto_awesome_rounded,
                                      size: 15, color: pal.muted)
                                  : null,
                            ),
                          );
                        }),
                        GestureDetector(
                          onTap: () => _pickCustomAccent(context, s),
                          child: Container(
                            width: 30,
                            height: 30,
                            decoration: BoxDecoration(
                              color: pal.inset,
                              shape: BoxShape.circle,
                              border: Border.all(color: pal.borderSubtle),
                            ),
                            child: Icon(Icons.colorize, size: 15, color: pal.onBg),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                  ],
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(l.t('Тема как в системе', 'Follow system theme'),
                        style: TextStyle(color: pal.onBg)),
                    subtitle: Text(
                        l.t('Светлая днём, тёмная ночью',
                            'Light by day, dark at night'),
                        style: TextStyle(fontSize: 12, color: pal.muted)),
                    value: s.followSystemTheme,
                    onChanged: (v) =>
                        onUpdateTheme(s.copyWith(followSystemTheme: v)),
                  ),
                  const SizedBox(height: 8),
                  _label(pal, l.t('Размер текста', 'Text size')),
                  const SizedBox(height: 8),
                  PillSelector<TextSizeOption>(
                    items: [
                      (TextSizeOption.small, l.t('Мелкий', 'Small')),
                      (TextSizeOption.normal, l.t('Обычный', 'Normal')),
                      (TextSizeOption.large, l.t('Крупный', 'Large')),
                    ],
                    selected: settings.textSize,
                    settings: s,
                    palette: pal,
                    onSelect: (v) =>
                        onUpdateSettings(settings.copyWith(textSize: v)),
                  ),
                  const SizedBox(height: 16),
                  _label(pal, l.t('Форма карточек', 'Card shape')),
                  const SizedBox(height: 8),
                  PillSelector<CardShape>(
                    items: CardShape.values
                        .map((e) => (e, _cardShapeLabel(e, l)))
                        .toList(),
                    selected: s.cardShape,
                    settings: s,
                    palette: pal,
                    onSelect: (v) => onUpdateTheme(s.copyWith(cardShape: v)),
                  ),

                  const SizedBox(height: 16),
                  _label(pal, l.t('Фон приложения', 'App background')),
                  const SizedBox(height: 8),
                  PillSelector<BgStyle>(
                    items: BgStyle.values
                        .map((e) => (e, _bgStyleLabel(e, l)))
                        .toList(),
                    selected: s.bgStyle,
                    settings: s,
                    palette: pal,
                    onSelect: (v) => onUpdateTheme(s.copyWith(bgStyle: v)),
                  ),
                  const SizedBox(height: 16),
                  _label(pal, l.t('Скорость анимаций', 'Animation speed')),
                  const SizedBox(height: 8),
                  PillSelector<AnimMode>(
                    items: AnimMode.values
                        .map((e) => (e, _animModeLabel(e, l)))
                        .toList(),
                    selected: s.animation,
                    settings: s,
                    palette: pal,
                    onSelect: (v) => onUpdateTheme(s.copyWith(animation: v)),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _label(pal, l.t('Прозрачность карточек', 'Card opacity')),
                      Text(
                        '${(s.cardAlpha * 100).round()}%',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: pal.readableAccent,
                        ),
                      ),
                    ],
                  ),
                  Slider(
                    value: s.cardAlpha,
                    min: 0.12,
                    max: 1.0,
                    onChanged: (v) => onUpdateTheme(s.copyWith(cardAlpha: v)),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _dot(Color c) => Container(
        width: 10,
        height: 10,
        decoration: BoxDecoration(color: c, shape: BoxShape.circle),
      );

  String _cardShapeLabel(CardShape e, AppL10n l) => switch (e) {
        CardShape.square => l.t('Квадрат', 'Square'),
        CardShape.soft => l.t('Мягкие', 'Soft'),
        CardShape.round => l.t('Круглые', 'Round'),
        CardShape.pill => l.t('Капсулы', 'Pill'),
      };

  String _bgStyleLabel(BgStyle e, AppL10n l) => switch (e) {
        BgStyle.solid => l.t('Цвет', 'Solid'),
        BgStyle.gradient => l.t('Градиент', 'Gradient'),
        BgStyle.aurora => l.t('Сияние', 'Glow'),
      };

  String _animModeLabel(AnimMode e, AppL10n l) => switch (e) {
        AnimMode.off => l.t('Выкл', 'Off'),
        AnimMode.normal => l.t('Обычные', 'Normal'),
        AnimMode.slow => l.t('Плавные', 'Smooth'),
      };

  Future<void> _pickCustomAccent(BuildContext context, ThemeSettings s) async {
    final l = settings.l10n;
    final cur = s.accentOverride != 0 ? Color(s.accentOverride) : const Color(0xFF7C5CFF);
    final ctrl = TextEditingController(
      text: cur.toARGB32().toRadixString(16).substring(2).toUpperCase(),
    );
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l.t('Свой акцентный цвет (HEX)', 'Custom Accent Color (HEX)')),
        content: TextField(
          controller: ctrl,
          maxLength: 6,
          decoration: const InputDecoration(
            prefixText: '#',
            hintText: 'DA6EFF',
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(l.t('Отмена', 'Cancel'))),
          FilledButton(
            onPressed: () {
              final hex = ctrl.text.replaceAll('#', '').trim();
              final val = int.tryParse('FF$hex', radix: 16);
              if (val != null) {
                onUpdateTheme(s.copyWith(accentOverride: val));
              }
              Navigator.pop(ctx);
            },
            child: Text(l.t('Применить', 'Apply')),
          ),
        ],
      ),
    );
  }

  Widget _label(ThemePalette pal, String text) => Text(
        text,
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w700,
          color: pal.onBg,
        ),
      );
}

class _LiveThemePreview extends StatelessWidget {
  const _LiveThemePreview({
    required this.settings,
    required this.palette,
    required this.l,
  });

  final ThemeSettings settings;
  final ThemePalette palette;
  final AppL10n l;

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      settings: settings,
      palette: palette,
      padding: const EdgeInsets.all(16),
      accentGlow: palette.accent,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: palette.accent,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  l.t('УРОК 2', 'LESSON 2'),
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: palette.accentFg,
                  ),
                ),
              ),
              const Spacer(),
              Text(
                '18:42',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: palette.onBg,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            l.t('Алгебра · каб. 304', 'Algebra · rm. 304'),
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: palette.onBg,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            l.t('Превью активной темы, шрифта и формы карточек',
                'Preview of active theme, font, and card shape'),
            style: TextStyle(fontSize: 12.5, color: palette.muted),
          ),
        ],
      ),
    );
  }
}

class _SwatchRow extends StatelessWidget {
  const _SwatchRow({
    required this.label,
    required this.colors,
    required this.selected,
    required this.palette,
    required this.onSelect,
  });

  final String label;
  final List<int> colors;
  final int selected;
  final ThemePalette palette;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: TextStyle(fontSize: 12.5, color: palette.muted)),
        const SizedBox(height: 6),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: colors.map((c) {
            final sel = selected == c;
            return GestureDetector(
              onTap: () => onSelect(c),
              child: Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: Color(c),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: sel ? palette.accent : palette.borderSubtle,
                    width: sel ? 2.5 : 1,
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }
}
