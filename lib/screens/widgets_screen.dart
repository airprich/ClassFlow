import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/classflow_models.dart';
import '../models/theme_settings.dart';
import '../theme/palettes.dart';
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

  static const _sizeTypes = ['2x2', '4x2', '4x4', 'lock'];
  static const _sizeLabels = ['2×2', '4×2', '4×4', '2×1 Лок'];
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
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            supported
                ? 'Запрос на добавление виджета ${_sizeLabels[_previewSizeIndex]} отправлен'
                : 'Удерживайте рабочий стол Android → Виджеты → ClassFlow',
          ),
        ),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Удерживайте рабочий стол Android → Виджеты → ClassFlow'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.settings.themeSettings;
    final pal = activePalette(widget.settings);
    final spec = specForWidget(s, pal);
    final live = computeLiveScheduleStatus(
      DateTime.now(),
      widget.schedule,
      widget.bells,
    );
    final isClassic = s.widgetStyle == WidgetStyle.classic;

    return ThemedBackground(
      settings: s,
      palette: pal,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          title: const Text('Виджеты рабочего стола'),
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
              settings: s,
              spec: spec,
              live: live,
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: _pinWidget,
                icon: const Icon(Icons.add_to_home_screen, size: 18),
                label: Text('Добавить ${_sizeLabels[_previewSizeIndex]} на рабочий стол'),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Стиль виджета',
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
                itemCount: WidgetStyle.values.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (context, i) {
                  final st = WidgetStyle.values[i];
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
                      'Фон классического виджета',
                      style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: pal.onBg),
                    ),
                    const SizedBox(height: 8),
                    PillSelector<WidgetBg>(
                      items: WidgetBg.values.map((e) => (e, e.label)).toList(),
                      selected: s.widgetBg,
                      settings: s,
                      palette: pal,
                      onSelect: (v) =>
                          widget.onUpdateTheme(s.copyWith(widgetBg: v)),
                    ),
                    const SizedBox(height: 16),
                  ],
                  Text(
                    'Скругление углов',
                    style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: pal.onBg),
                  ),
                  const SizedBox(height: 8),
                  PillSelector<CardShape>(
                    items: CardShape.values.map((e) => (e, e.label)).toList(),
                    selected: s.widgetCorner,
                    settings: s,
                    palette: pal,
                    onSelect: (v) =>
                        widget.onUpdateTheme(s.copyWith(widgetCorner: v)),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Прозрачность фона',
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
                        'Масштаб текста',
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
                    'Цвет текста',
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
    required this.settings,
    required this.spec,
    required this.live,
  });

  final int sizeIndex;
  final ThemeSettings settings;
  final WidgetVisualSpec spec;
  final LiveScheduleStatus live;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(settings.widgetCorner.widgetRadius);
    final ts = settings.widgetTextScale;
    final countdown =
        live.remainingSeconds > 0 ? formatMMSS(live.remainingSeconds) : '—';

    return Center(
      child: AnimatedContainer(
        duration: settings.animDuration(220),
        width: sizeIndex == 0 ? 210 : double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          borderRadius: radius,
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [spec.bgA, spec.bgB],
          ),
          border: Border.all(color: spec.borderColor, width: 1.2),
          boxShadow: spec.glow
              ? [
                  BoxShadow(
                    color: spec.accent.withValues(alpha: 0.24),
                    blurRadius: 20,
                  )
                ]
              : null,
        ),
        child: switch (sizeIndex) {
          0 => Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'CLASSFLOW',
                  style: TextStyle(
                    fontSize: 10 * ts,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.1,
                    color: spec.accent,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  live.headline,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 16 * ts,
                    fontWeight: FontWeight.w700,
                    color: spec.textColor,
                  ),
                ),
                const SizedBox(height: 6),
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
          3 => Row(
              children: [
                Container(
                  width: 6,
                  height: 28,
                  decoration: BoxDecoration(
                    color: spec.accent,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    live.headline,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 15 * ts,
                      fontWeight: FontWeight.w700,
                      color: spec.textColor,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  countdown,
                  style: TextStyle(
                    fontSize: 18 * ts,
                    fontWeight: FontWeight.w800,
                    color: spec.accent,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          _ => Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      'CLASSFLOW',
                      style: TextStyle(
                        fontSize: 10 * ts,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.1,
                        color: spec.accent,
                      ),
                    ),
                    const Spacer(),
                    if (live.nextLesson != null)
                      Flexible(
                        child: Text(
                          'Далее: ${live.nextLesson!.subject}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11 * ts,
                            color: spec.mutedColor,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        live.headline,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 18 * ts,
                          fontWeight: FontWeight.w800,
                          color: spec.textColor,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      countdown,
                      style: TextStyle(
                        fontSize: 22 * ts,
                        fontWeight: FontWeight.w800,
                        color: spec.textColor,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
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
                if (sizeIndex == 2 && live.todayLessons.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  ...live.todayLessons.map(
                    (slot) => Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Row(
                        children: [
                          Text(
                            '${slot.number}. ',
                            style: TextStyle(fontSize: 12 * ts, color: spec.accent),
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
                              fontSize: 11 * ts,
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
