import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/classflow_models.dart';
import '../models/theme_settings.dart';
import '../theme/palettes.dart';
import '../utils/app_l10n.dart';
import '../utils/schedule_timer.dart';
import '../utils/theme_helper.dart';
import '../widgets/glass_card.dart';
import '../widgets/pill_selector.dart';
import '../widgets/themed_background.dart';

class WidgetsScreen extends StatefulWidget {
  const WidgetsScreen({
    super.key,
    required this.settings,
    required this.schedule,
    required this.bells,
    required this.onUpdateTheme,
  });

  final AppSettings settings;
  final WeeklySchedule schedule;
  final List<BellSlot> bells;
  final ValueChanged<ThemeSettings> onUpdateTheme;

  @override
  State<WidgetsScreen> createState() => _WidgetsScreenState();
}

class _WidgetsScreenState extends State<WidgetsScreen> {
  static const _channel = MethodChannel('com.classflow.app/widgets');

  int _previewSizeIndex = 1; // 0: 2x2, 1: 4x2, 2: 4x4, 3: 2x1 Лок
  Uint8List? _nativeArtBytes;
  String _nativeArtKey = '';
  final Map<String, Uint8List> _styleCardArt = {};
  double _styleCardAlpha = -1;

  static const _nativeStyles = [
    WidgetStyle.classic,
    WidgetStyle.neon,
    WidgetStyle.glass,
    WidgetStyle.minimal,
    WidgetStyle.cyber,
    WidgetStyle.nature,
    WidgetStyle.liquid,
    WidgetStyle.darkFantasy,
    WidgetStyle.retro,
    WidgetStyle.elegant,
    WidgetStyle.space,
  ];

  static const _sizeTypes = ['2x2', '4x2', '4x4', 'lock'];
  static const _sizeLabels = ['2×2', '4×2', '4×4', '2×1'];
  static const List<int> _textSwatches = [
    0, // Авто
    0xFFFFFFFF,
    0xFF0F172A,
    0xFF7DD3FC,
    0xFFFF2BD6,
    0xFF00FF9C,
    0xFFFBBF24,
  ];

  Future<void> _pinWidget() async {
    final kind = _sizeTypes[_previewSizeIndex];
    try {
      final supported = await _channel.invokeMethod<bool>(
            'pinWidget',
            {'size': kind},
          ) ??
          false;
      if (!mounted) return;
      final l = widget.settings.l10n;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            supported
                ? l.t(
                    'Запрос на добавление виджета ${_sizeLabels[_previewSizeIndex]} отправлен',
                    'Pin request sent for ${_sizeLabels[_previewSizeIndex]} widget',
                    kk: '${_sizeLabels[_previewSizeIndex]} виджетін қосу сұранысы жіберілді',
                    uk: 'Запит на додавання віджета ${_sizeLabels[_previewSizeIndex]} надіслано')
                : l.t(
                    'Удерживайте рабочий стол Android → Виджеты → ClassFlow',
                    'Long-press Android home screen → Widgets → ClassFlow'),
          ),
        ),
      );
    } catch (_) {
      if (!mounted) return;
      final l = widget.settings.l10n;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(l.t(
              'Удерживайте рабочий стол Android → Виджеты → ClassFlow',
              'Long-press Android home screen → Widgets → ClassFlow')),
        ),
      );
    }
  }

  @override
  void initState() {
    super.initState();
    _loadNativePreviewArt();
    _loadAllStyleCards();
  }

  @override
  void didUpdateWidget(covariant WidgetsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.settings.themeSettings.widgetStyle !=
            widget.settings.themeSettings.widgetStyle ||
        oldWidget.settings.themeSettings.widgetAlpha !=
            widget.settings.themeSettings.widgetAlpha) {
      _loadNativePreviewArt();
    }
    if (oldWidget.settings.themeSettings.widgetAlpha !=
        widget.settings.themeSettings.widgetAlpha) {
      _loadAllStyleCards();
    }
  }

  Future<void> _loadAllStyleCards() async {
    final alpha = widget.settings.themeSettings.widgetAlpha;
    if ((_styleCardAlpha - alpha).abs() < 0.005 && _styleCardArt.isNotEmpty) {
      return;
    }
    _styleCardAlpha = alpha;
    for (final st in _nativeStyles) {
      if (st == WidgetStyle.classic) continue;
      try {
        final bytes = await _channel.invokeMethod<Uint8List>(
          'renderWidgetStyleArt',
          {
            'style': st.name,
            'size': '4x2',
            'alpha': alpha,
            'widthDp': 320.0,
            'heightDp': 150.0,
          },
        );
        if (!mounted) return;
        if (bytes != null) {
          setState(() => _styleCardArt[st.name] = bytes);
        }
      } catch (_) {}
    }
  }

  (double, double) _dimsForIndex(int idx) => switch (idx) {
        0 => (160.0, 160.0), // 2x2
        2 => (320.0, 300.0), // 4x4
        3 => (220.0, 76.0),  // 2x1 lock
        _ => (320.0, 150.0), // 4x2
      };

  Future<void> _loadNativePreviewArt() async {
    final ts = widget.settings.themeSettings;
    if (ts.widgetStyle == WidgetStyle.classic) {
      if (mounted && _nativeArtBytes != null) {
        setState(() {
          _nativeArtBytes = null;
          _nativeArtKey = '';
        });
      }
      return;
    }
    final kind = _sizeTypes[_previewSizeIndex];
    final (wDp, hDp) = _dimsForIndex(_previewSizeIndex);
    final key = '${ts.widgetStyle.name}-$kind-${ts.widgetAlpha.toStringAsFixed(2)}';
    if (key == _nativeArtKey) return;
    try {
      final bytes = await _channel.invokeMethod<Uint8List>(
        'renderWidgetStyleArt',
        {
          'style': ts.widgetStyle.name,
          'size': kind,
          'alpha': ts.widgetAlpha,
          'widthDp': wDp,
          'heightDp': hDp,
        },
      );
      if (mounted && bytes != null) {
        setState(() {
          _nativeArtBytes = bytes;
          _nativeArtKey = key;
        });
      }
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.settings.themeSettings;
    final l = widget.settings.l10n;
    final pal = activePalette(widget.settings,
        platformBrightness: MediaQuery.platformBrightnessOf(context));
    final spec = specForWidget(s, pal);
    final live = computeLiveScheduleStatus(
      DateTime.now(),
      widget.schedule,
      widget.bells,
      language: widget.settings.language,
    );
    final isClassic = s.widgetStyle == WidgetStyle.classic;

    return ThemedBackground(
      settings: s,
      palette: pal,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          title: Text(l.t('Виджеты рабочего стола', 'Home Screen Widgets')),
        ),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          children: [
            PillSelector<int>(
              items: List.generate(_sizeLabels.length, (i) => (i, _sizeLabels[i])),
              selected: _previewSizeIndex,
              settings: s,
              palette: pal,
              onSelect: (i) {
                setState(() => _previewSizeIndex = i);
                _loadNativePreviewArt();
              },
            ),
            const SizedBox(height: 12),
            _LiveWidgetPreview(
              sizeIndex: _previewSizeIndex,
              appSettings: widget.settings,
              spec: spec,
              live: live,
              nativeArtBytes: _nativeArtBytes,
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: _pinWidget,
                icon: const Icon(Icons.add_to_home_screen, size: 18),
                label: Text(l.t(
                    'Добавить ${_sizeLabels[_previewSizeIndex]} на рабочий стол',
                    'Add ${_sizeLabels[_previewSizeIndex]} to home screen',
                    kk: '${_sizeLabels[_previewSizeIndex]} виджетін жұмыс үстеліне қосу',
                    uk: 'Додати ${_sizeLabels[_previewSizeIndex]} на робочий стіл')),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              l.t('Стиль виджета', 'Widget style'),
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: pal.onBg,
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              height: 156,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: _nativeStyles.length,
                separatorBuilder: (_, __) => const SizedBox(width: 12),
                itemBuilder: (context, i) {
                  final st = _nativeStyles[i];
                  final sel = s.widgetStyle == st;
                  final cardSpec = specForWidget(s.copyWith(widgetStyle: st), pal);
                  final art = st == WidgetStyle.classic ? null : _styleCardArt[st.name];
                  return GestureDetector(
                    onTap: () => widget.onUpdateTheme(s.copyWith(widgetStyle: st)),
                    child: SizedBox(
                      width: 288,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          AspectRatio(
                            aspectRatio: 320.0 / 150.0,
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 180),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                  color: sel ? pal.accent : pal.borderSubtle,
                                  width: sel ? 2.5 : 1.0,
                                ),
                              ),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(18),
                                child: Stack(
                                  fit: StackFit.expand,
                                  children: [
                                    if (art != null)
                                      Image.memory(
                                        art,
                                        fit: BoxFit.fill,
                                        gaplessPlayback: true,
                                      )
                                    else
                                      Container(
                                        decoration: BoxDecoration(
                                          gradient: LinearGradient(
                                            begin: Alignment.topLeft,
                                            end: Alignment.bottomRight,
                                            colors: [cardSpec.bgA, cardSpec.bgB],
                                          ),
                                        ),
                                      ),
                                    Padding(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 14, vertical: 10),
                                      child: Row(
                                        children: [
                                          Expanded(
                                            flex: 60,
                                            child: Column(
                                              mainAxisAlignment:
                                                  MainAxisAlignment.center,
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  st.label,
                                                  maxLines: 1,
                                                  overflow: TextOverflow.ellipsis,
                                                  style: TextStyle(
                                                    fontSize: 12,
                                                    fontWeight: FontWeight.w700,
                                                    color: cardSpec.mutedColor,
                                                  ),
                                                ),
                                                const SizedBox(height: 2),
                                                Text(
                                                  '10:25',
                                                  style: TextStyle(
                                                    fontSize: 24,
                                                    height: 1.05,
                                                    fontWeight: FontWeight.w700,
                                                    color: cardSpec.textColor,
                                                    fontFeatures: const [
                                                      FontFeature.tabularFigures()
                                                    ],
                                                  ),
                                                ),
                                                const SizedBox(height: 2),
                                                Text(
                                                  l.t('Математика', 'Mathematics'),
                                                  maxLines: 1,
                                                  overflow: TextOverflow.ellipsis,
                                                  style: TextStyle(
                                                    fontSize: 12,
                                                    fontWeight: FontWeight.w600,
                                                    color: cardSpec.textColor,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                          Expanded(
                                            flex: 40,
                                            child: Column(
                                              mainAxisAlignment:
                                                  MainAxisAlignment.center,
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.end,
                                              children: [
                                                Text(
                                                  '18:40',
                                                  style: TextStyle(
                                                    fontSize: 18,
                                                    fontWeight: FontWeight.w700,
                                                    color: cardSpec.accent,
                                                    fontFeatures: const [
                                                      FontFeature.tabularFigures()
                                                    ],
                                                  ),
                                                ),
                                                const SizedBox(height: 2),
                                                Text(
                                                  l.t('до звонка', 'left'),
                                                  maxLines: 1,
                                                  style: TextStyle(
                                                    fontSize: 10,
                                                    color: cardSpec.mutedColor,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    if (sel)
                                      Positioned(
                                        top: 8,
                                        right: 8,
                                        child: Container(
                                          padding: const EdgeInsets.all(4),
                                          decoration: BoxDecoration(
                                            color: pal.accent,
                                            shape: BoxShape.circle,
                                          ),
                                          child: Icon(
                                            Icons.check_rounded,
                                            size: 14,
                                            color: pal.accentFg,
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 16),
            GlassCard(
              settings: s,
              palette: pal,
              padding: const EdgeInsets.all(kCardPadding),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (isClassic) ...[
                    Text(
                      l.t('Фон классического виджета',
                          'Classic widget background'),
                      style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: pal.onBg),
                    ),
                    const SizedBox(height: 8),
                    PillSelector<WidgetBg>(
                      items: WidgetBg.values
                          .map((e) => (
                                e,
                                switch (e) {
                                  WidgetBg.solid => l.t('Сплошной', 'Solid'),
                                  WidgetBg.gradient =>
                                    l.t('Градиент', 'Gradient'),
                                  WidgetBg.glass => l.t('Стекло', 'Glass'),
                                }
                              ))
                          .toList(),
                      selected: s.widgetBg,
                      settings: s,
                      palette: pal,
                      onSelect: (v) =>
                          widget.onUpdateTheme(s.copyWith(widgetBg: v)),
                    ),
                    const SizedBox(height: 16),
                  ],
                  Text(
                    l.t('Что показывать на виджете', 'Widget content'),
                    style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: pal.onBg),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(l.t('Кабинет', 'Room'),
                        style: TextStyle(color: pal.onBg)),
                    value: s.widgetShowRoom,
                    onChanged: (v) =>
                        widget.onUpdateTheme(s.copyWith(widgetShowRoom: v)),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(l.t('Следующий урок', 'Next class'),
                        style: TextStyle(color: pal.onBg)),
                    value: s.widgetShowNext,
                    onChanged: (v) =>
                        widget.onUpdateTheme(s.copyWith(widgetShowNext: v)),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(l.t('Полоса прогресса', 'Progress bar'),
                        style: TextStyle(color: pal.onBg)),
                    value: s.widgetShowProgress,
                    onChanged: (v) =>
                        widget.onUpdateTheme(s.copyWith(widgetShowProgress: v)),
                  ),
                  const Divider(height: 20),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        l.t('Прозрачность фона', 'Background opacity'),
                        style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: pal.onBg),
                      ),
                      Text(
                        '${(s.widgetAlpha * 100).round()}%',
                        style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: pal.readableAccent),
                      ),
                    ],
                  ),
                  Slider(
                    value: s.widgetAlpha,
                    min: 0.2,
                    max: 1.0,
                    onChanged: (v) =>
                        widget.onUpdateTheme(s.copyWith(widgetAlpha: v)),
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        l.t('Масштаб текста', 'Text scale'),
                        style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: pal.onBg),
                      ),
                      Text(
                        '${s.widgetTextScale.toStringAsFixed(2)}×',
                        style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: pal.readableAccent),
                      ),
                    ],
                  ),
                  Slider(
                    value: s.widgetTextScale,
                    min: 0.85,
                    max: 1.25,
                    onChanged: (v) =>
                        widget.onUpdateTheme(s.copyWith(widgetTextScale: v)),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    l.t('Цвет текста', 'Text color'),
                    style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: pal.onBg),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: _textSwatches.map((c) {
                      final sel = s.widgetTextColor == c;
                      return GestureDetector(
                        onTap: () =>
                            widget.onUpdateTheme(s.copyWith(widgetTextColor: c)),
                        child: Container(
                          width: 32,
                          height: 32,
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
                                  size: 16, color: pal.muted)
                              : null,
                        ),
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LiveWidgetPreview extends StatelessWidget {
  const _LiveWidgetPreview({
    required this.sizeIndex,
    required this.appSettings,
    required this.spec,
    required this.live,
    required this.nativeArtBytes,
  });

  final int sizeIndex;
  final AppSettings appSettings;
  final WidgetVisualSpec spec;
  final LiveScheduleStatus live;
  final Uint8List? nativeArtBytes;

  @override
  Widget build(BuildContext context) {
    final s = appSettings.themeSettings;
    final l = appSettings.l10n;
    final radius = BorderRadius.circular(24);
    final ts = s.widgetTextScale;
    final countdown =
        live.remainingSeconds > 0 ? formatMMSS(live.remainingSeconds) : '—';
    final room = (s.widgetShowRoom &&
            appSettings.showRoom &&
            live.currentLesson != null &&
            live.currentLesson!.room.isNotEmpty)
        ? ' · ${live.currentLesson!.room}'
        : '';
    final subLabel = '${live.ringLabel}$room';
    final isStyled4x2 =
        sizeIndex == 1 && s.widgetStyle != WidgetStyle.classic;

    // Exact aspect ratios matching _dimsForIndex in _WidgetsScreenState:
    // 0: 160x160 (1:1), 1: 320x150, 2: 320x300, 3: 220x76
    final (targetW, targetH) = switch (sizeIndex) {
      0 => (176.0, 176.0),
      2 => (320.0, 300.0),
      3 => (240.0, 240.0 * 76.0 / 220.0),
      _ => (320.0, 150.0),
    };

    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: targetW),
        child: AspectRatio(
          aspectRatio: targetW / targetH,
          child: ClipRRect(
            borderRadius: radius,
            child: Stack(
              fit: StackFit.expand,
              children: [
                if (nativeArtBytes != null)
                  Image.memory(
                    nativeArtBytes!,
                    fit: BoxFit.fill,
                    gaplessPlayback: true,
                  )
                else
                  Container(
                    decoration: BoxDecoration(
                      borderRadius: radius,
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [spec.bgA, spec.bgB],
                      ),
                      border: Border.all(color: spec.borderColor, width: 1.0),
                    ),
                  ),
                Padding(
                  padding: const EdgeInsets.all(14),
                  child: isStyled4x2
                      ? _buildStyled4x2(context, s, l, ts, countdown)
                      : switch (sizeIndex) {
                          // 2x1
                          3 => Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        live.headline,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 15 * ts,
                                          fontWeight: FontWeight.w700,
                                          color: spec.textColor,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        subLabel,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 11 * ts,
                                          color: spec.mutedColor,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Text(
                                  countdown,
                                  style: TextStyle(
                                    fontSize: 21 * ts,
                                    fontWeight: FontWeight.w800,
                                    color: spec.accent,
                                    fontFeatures: const [
                                      FontFeature.tabularFigures()
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          // 2x2
                          0 => Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${live.headline}$room',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 14 * ts,
                                    fontWeight: FontWeight.w700,
                                    color: spec.textColor,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Center(
                                  child: Text(
                                    countdown,
                                    style: TextStyle(
                                      fontSize: 26 * ts,
                                      fontWeight: FontWeight.w800,
                                      color: spec.textColor,
                                      fontFeatures: const [
                                        FontFeature.tabularFigures()
                                      ],
                                    ),
                                  ),
                                ),
                                Center(
                                  child: Text(
                                    live.ringLabel,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 10.5 * ts,
                                      color: spec.mutedColor,
                                    ),
                                  ),
                                ),
                                if (s.widgetShowNext) ...[
                                  const SizedBox(height: 8),
                                  Text(
                                    live.nextLesson != null
                                        ? l.t(
                                            'Далее: ${live.nextLesson!.subject}',
                                            'Next: ${live.nextLesson!.subject}',
                                            kk: 'Келесі: ${live.nextLesson!.subject}',
                                            uk: 'Далі: ${live.nextLesson!.subject}')
                                        : live.statusLine,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 10.5 * ts,
                                      color: spec.mutedColor,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          // 4x4 (and classic 4x2 fallback)
                          _ => SingleChildScrollView(
                              physics: const NeverScrollableScrollPhysics(),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              '${live.headline}$room',
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                fontSize: 16 * ts,
                                                fontWeight: FontWeight.w800,
                                                color: spec.textColor,
                                              ),
                                            ),
                                            const SizedBox(height: 2),
                                            Text(
                                              live.ringLabel,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                fontSize: 11.5 * ts,
                                                color: spec.mutedColor,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      Text(
                                        countdown,
                                        style: TextStyle(
                                          fontSize: 24 * ts,
                                          fontWeight: FontWeight.w800,
                                          color: spec.textColor,
                                          fontFeatures: const [
                                            FontFeature.tabularFigures()
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                  if (s.widgetShowProgress) ...[
                                    const SizedBox(height: 8),
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(50),
                                      child: LinearProgressIndicator(
                                        value: live.progress / 100.0,
                                        minHeight: 5,
                                        backgroundColor: spec.textColor
                                            .withValues(alpha: 0.16),
                                        valueColor:
                                            AlwaysStoppedAnimation<Color>(
                                                spec.accent),
                                      ),
                                    ),
                                  ],
                                  if (s.widgetShowNext &&
                                      live.nextLesson != null) ...[
                                    const SizedBox(height: 6),
                                    Text(
                                      l.t(
                                          'Далее: ${live.nextLesson!.subject} (${live.nextLesson!.startTime})',
                                          'Next: ${live.nextLesson!.subject} (${live.nextLesson!.startTime})',
                                          kk: 'Келесі: ${live.nextLesson!.subject} (${live.nextLesson!.startTime})',
                                          uk: 'Далі: ${live.nextLesson!.subject} (${live.nextLesson!.startTime})'),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 11.5 * ts,
                                        color: spec.mutedColor,
                                      ),
                                    ),
                                  ],
                                  if (sizeIndex == 2 &&
                                      live.todayLessons.isNotEmpty) ...[
                                    const SizedBox(height: 8),
                                    ...live.todayLessons.map(
                                      (slot) => Padding(
                                        padding:
                                            const EdgeInsets.only(bottom: 3),
                                        child: Row(
                                          children: [
                                            Text(
                                              '${slot.number}. ',
                                              style: TextStyle(
                                                  fontSize: 11.5 * ts,
                                                  fontWeight: FontWeight.w700,
                                                  color: spec.accent),
                                            ),
                                            Expanded(
                                              child: Text(
                                                slot.subject,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: TextStyle(
                                                    fontSize: 11.5 * ts,
                                                    color: spec.textColor),
                                              ),
                                            ),
                                            const SizedBox(width: 8),
                                            Text(
                                              slot.startTime,
                                              style: TextStyle(
                                                fontSize: 11 * ts,
                                                color: spec.mutedColor,
                                                fontFeatures: const [
                                                  FontFeature.tabularFigures()
                                                ],
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                        },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStyled4x2(
    BuildContext context,
    ThemeSettings s,
    AppL10n l,
    double ts,
    String countdown,
  ) {
    final now = DateTime.now();
    final hhmm =
        '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';
    final hasChip =
        s.widgetStyle == WidgetStyle.neon || s.widgetStyle == WidgetStyle.glass;
    final hasBottom =
        s.widgetStyle == WidgetStyle.neon || s.widgetStyle == WidgetStyle.retro;
    final isRemainCard = s.widgetStyle == WidgetStyle.nature ||
        s.widgetStyle == WidgetStyle.darkFantasy ||
        s.widgetStyle == WidgetStyle.elegant;
    final isMinimalLow = s.widgetStyle == WidgetStyle.minimal;
    final nextSubj = live.nextLesson?.subject ?? l.t('Нет', 'None');
    final nextTime = live.nextLesson?.startTime ?? '';

    return Column(
      children: [
        Expanded(
          child: Row(
            children: [
              Expanded(
                flex: 60,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l.t('Сегодня', 'Today'),
                      maxLines: 1,
                      style: TextStyle(
                          fontSize: 11 * ts, color: spec.mutedColor),
                    ),
                    Text(
                      hhmm,
                      style: TextStyle(
                        fontSize: 32 * ts,
                        height: 1.05,
                        fontWeight: FontWeight.w700,
                        color: spec.textColor,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                    const SizedBox(height: 2),
                    Container(
                      padding: hasChip
                          ? const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 2)
                          : EdgeInsets.zero,
                      decoration: hasChip
                          ? BoxDecoration(
                              color: spec.accent.withValues(alpha: 0.72),
                              borderRadius: BorderRadius.circular(8),
                            )
                          : null,
                      child: Text(
                        live.headline,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 14 * ts,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                flex: 40,
                child: Padding(
                  padding: const EdgeInsets.only(left: 10),
                  child: isMinimalLow
                      ? Align(
                          alignment: const Alignment(0, 0.55),
                          child: Text(
                            countdown,
                            style: TextStyle(
                              fontSize: 18 * ts,
                              fontWeight: FontWeight.w700,
                              color: spec.textColor,
                            ),
                          ),
                        )
                      : isRemainCard
                          ? Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  l.t('До конца', 'Ends in'),
                                  style: TextStyle(
                                      fontSize: 10.5 * ts,
                                      color: spec.mutedColor),
                                ),
                                Text(
                                  countdown,
                                  style: TextStyle(
                                    fontSize: 20 * ts,
                                    fontWeight: FontWeight.w700,
                                    color: spec.textColor,
                                  ),
                                ),
                              ],
                            )
                          : !hasBottom
                              ? Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      l.t('Следующий:', 'Next:'),
                                      style: TextStyle(
                                          fontSize: 10.5 * ts,
                                          color: spec.mutedColor),
                                    ),
                                    Text(
                                      nextSubj,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 14 * ts,
                                        fontWeight: FontWeight.w700,
                                        color: spec.textColor,
                                      ),
                                    ),
                                    if (nextTime.isNotEmpty)
                                      Text(
                                        '$nextTime ›',
                                        style: TextStyle(
                                          fontSize: 13 * ts,
                                          color: spec.textColor,
                                        ),
                                      ),
                                  ],
                                )
                              : const SizedBox.shrink(),
                ),
              ),
            ],
          ),
        ),
        if (hasBottom)
          Row(
            children: [
              Text(
                '${l.t('До конца:', 'Ends in:')} $countdown',
                style: TextStyle(
                  fontSize: 11.5 * ts,
                  fontWeight: FontWeight.w700,
                  color: spec.textColor,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  nextTime.isNotEmpty
                      ? '${l.t('Следующий:', 'Next:')} $nextSubj • $nextTime'
                      : '',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.end,
                  style: TextStyle(
                      fontSize: 11 * ts, color: spec.mutedColor),
                ),
              ),
            ],
          ),
      ],
    );
  }
}
