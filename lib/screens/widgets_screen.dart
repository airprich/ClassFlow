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
                    'Pin request sent for ${_sizeLabels[_previewSizeIndex]} widget')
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
  }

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
    final key = '${ts.widgetStyle.name}-${ts.widgetAlpha.toStringAsFixed(2)}';
    if (key == _nativeArtKey) return;
    try {
      final bytes = await _channel.invokeMethod<Uint8List>(
        'renderWidgetStyleArt',
        {
          'style': ts.widgetStyle.name,
          'alpha': ts.widgetAlpha,
          'widthDp': 320.0,
          'heightDp': 150.0,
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
              onSelect: (i) => setState(() => _previewSizeIndex = i),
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
                    'Add ${_sizeLabels[_previewSizeIndex]} to home screen')),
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
              height: 42,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: _nativeStyles.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (context, i) {
                  final st = _nativeStyles[i];
                  final sel = s.widgetStyle == st;
                  return InkWell(
                    borderRadius: BorderRadius.circular(50),
                    onTap: () => widget.onUpdateTheme(s.copyWith(widgetStyle: st)),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: sel ? pal.accent : pal.inset,
                        borderRadius: BorderRadius.circular(50),
                        border: Border.all(
                          color: sel ? pal.accent : pal.borderSubtle,
                        ),
                      ),
                      child: Text(
                        st.label,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: sel ? pal.accentFg : pal.onBg,
                        ),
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
  void initState() {
    super.initState();
    _loadNativePreviewArt();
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
  }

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
    final key = '${ts.widgetStyle.name}-${ts.widgetAlpha.toStringAsFixed(2)}';
    if (key == _nativeArtKey) return;
    try {
      final bytes = await _channel.invokeMethod<Uint8List>(
        'renderWidgetStyleArt',
        {
          'style': ts.widgetStyle.name,
          'alpha': ts.widgetAlpha,
          'widthDp': 320.0,
          'heightDp': 150.0,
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
    final s = appSettings.themeSettings;
    final l = appSettings.l10n;
    final radius = BorderRadius.circular(22);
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

    return Center(
      child: AnimatedContainer(
        duration: s.animDuration(220),
        width: sizeIndex == 0 ? 220 : double.infinity,
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(
          borderRadius: radius,
          gradient: nativeArtBytes == null
              ? LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [spec.bgA, spec.bgB],
                )
              : null,
          image: nativeArtBytes != null
              ? DecorationImage(
                  image: MemoryImage(nativeArtBytes!),
                  fit: BoxFit.fill,
                )
              : null,
          border: nativeArtBytes == null
              ? Border.all(color: spec.borderColor, width: 1.0)
              : null,
        ),
        child: switch (sizeIndex) {
          // 2x1
          3 => Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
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
                    fontSize: 21 * ts,
                    fontWeight: FontWeight.w800,
                    color: spec.accent,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          // 2x2
          0 => Column(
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
                const SizedBox(height: 10),
                Center(
                  child: Text(
                    countdown,
                    style: TextStyle(
                      fontSize: 28 * ts,
                      fontWeight: FontWeight.w800,
                      color: spec.textColor,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
                Center(
                  child: Text(
                    live.ringLabel,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11 * ts,
                      color: spec.mutedColor,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                if (s.widgetShowProgress) ...[
                  ClipRRect(
                    borderRadius: BorderRadius.circular(50),
                    child: LinearProgressIndicator(
                      value: live.progress / 100.0,
                      minHeight: 5,
                      backgroundColor: spec.textColor.withValues(alpha: 0.16),
                      valueColor: AlwaysStoppedAnimation<Color>(spec.accent),
                    ),
                  ),
                  const SizedBox(height: 6),
                ],
                if (s.widgetShowNext)
                  Text(
                    live.nextLesson != null
                        ? l.t('Далее: ${live.nextLesson!.subject}',
                            'Next: ${live.nextLesson!.subject}')
                        : live.statusLine,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11.5 * ts,
                      color: spec.mutedColor,
                    ),
                  ),
              ],
            ),
          // 4x2 and 4x4
          _ => Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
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
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
                if (s.widgetShowProgress) ...[
                  const SizedBox(height: 10),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(50),
                    child: LinearProgressIndicator(
                      value: live.progress / 100.0,
                      minHeight: 5,
                      backgroundColor: spec.textColor.withValues(alpha: 0.16),
                      valueColor: AlwaysStoppedAnimation<Color>(spec.accent),
                    ),
                  ),
                ],
                if (s.widgetShowNext && live.nextLesson != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    l.t(
                        'Далее: ${live.nextLesson!.subject} (${live.nextLesson!.startTime})',
                        'Next: ${live.nextLesson!.subject} (${live.nextLesson!.startTime})'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11.5 * ts,
                      color: spec.mutedColor,
                    ),
                  ),
                ],
                if (sizeIndex == 2 && live.todayLessons.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  ...live.todayLessons.map(
                    (slot) => Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Row(
                        children: [
                          Text(
                            '${slot.number}. ',
                            style: TextStyle(
                                fontSize: 12 * ts,
                                fontWeight: FontWeight.w700,
                                color: spec.accent),
                          ),
                          Expanded(
                            child: Text(
                              slot.subject,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                  fontSize: 12 * ts, color: spec.textColor),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            slot.startTime,
                            style: TextStyle(
                              fontSize: 11.5 * ts,
                              color: spec.mutedColor,
                              fontFeatures: const [FontFeature.tabularFigures()],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            ),
        },
      ),
    );
  }
}
