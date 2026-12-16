import 'package:flutter/material.dart';
import '../models/classflow_models.dart';
import '../models/theme_settings.dart';
import '../services/gemini_service.dart';
import '../theme/palettes.dart';
import '../utils/schedule_timer.dart';
import '../utils/theme_helper.dart';
import '../widgets/glass_card.dart';
import '../widgets/pill_selector.dart';
import '../widgets/themed_background.dart';

class SettingsScreen extends StatefulWidget {
  final AppSettings settings;
  final ValueChanged<AppSettings> onUpdateSettings;
  final ValueChanged<List<BellSlot>> onApplyBells;
  final VoidCallback onOpenThemes;
  final VoidCallback onOpenWidgets;
  final VoidCallback onResetAll;

  const SettingsScreen({
    super.key,
    required this.settings,
    required this.onUpdateSettings,
    required this.onApplyBells,
    required this.onOpenThemes,
    required this.onOpenWidgets,
    required this.onResetAll,
  });

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _testingApi = false;
  String? _testResult;
  bool _obscureKey = true;

  static const _models = [
    ('gemini-2.5-flash', 'Быстрая · Free Tier'),
    ('gemini-2.5-flash-lite', 'Лёгкая и экономичная'),
    ('gemini-2.5-pro', 'Сложные задачи'),
  ];

  Future<void> _testGemini() async {
    setState(() {
      _testingApi = true;
      _testResult = null;
    });
    try {
      final msg = await GeminiService.testConnection(
        apiKey: GeminiService.resolveApiKey(widget.settings),
        modelId: widget.settings.aiModel,
      );
      setState(() => _testResult = msg);
    } catch (e) {
      setState(() => _testResult = 'Ошибка: $e');
    } finally {
      if (mounted) setState(() => _testingApi = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = activePalette(widget.settings);
    final s = widget.settings;
    final ts = s.themeSettings;

    return ThemedBackground(
      settings: ts,
      palette: p,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          title: const Text('Настройки'),
        ),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          children: [
            // Быстрые переходы: Темы и Виджеты
            Row(
              children: [
                Expanded(
                  child: GlassCard(
                    settings: ts,
                    palette: p,
                    padding: const EdgeInsets.all(14),
                    onTap: widget.onOpenThemes,
                    child: Row(
                      children: [
                        Icon(Icons.palette_outlined,
                            color: p.readableAccent, size: 22),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Темы',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                    color: p.onBg),
                              ),
                              Text(
                                themeList
                                    .firstWhere(
                                      (t) => t.id == ts.themeId,
                                      orElse: () => themeList.first,
                                    )
                                    .name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(fontSize: 12, color: p.muted),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: GlassCard(
                    settings: ts,
                    palette: p,
                    padding: const EdgeInsets.all(14),
                    onTap: widget.onOpenWidgets,
                    child: Row(
                      children: [
                        Icon(Icons.widgets_outlined,
                            color: p.readableAccent, size: 22),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Виджеты',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                    color: p.onBg),
                              ),
                              Text(
                                ts.widgetStyle.label,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(fontSize: 12, color: p.muted),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // 1. Текст и контраст
            _sectionCard(
              p,
              ts,
              icon: Icons.text_fields,
              title: 'Текст и читаемость',
              children: [
                _label(p, 'Размер текста'),
                PillSelector<TextSizeOption>(
                  items: const [
                    (TextSizeOption.small, 'Мелкий'),
                    (TextSizeOption.normal, 'Обычный'),
                    (TextSizeOption.large, 'Крупный'),
                  ],
                  selected: s.textSize,
                  settings: ts,
                  palette: p,
                  onSelect: (v) =>
                      widget.onUpdateSettings(s.copyWith(textSize: v)),
                ),
                const SizedBox(height: 8),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text('Повышенный контраст',
                      style: TextStyle(color: p.onBg)),
                  value: s.highContrast,
                  onChanged: (v) =>
                      widget.onUpdateSettings(s.copyWith(highContrast: v)),
                ),
              ],
            ),

            // 2. Часы
            _sectionCard(
              p,
              ts,
              icon: Icons.access_time,
              title: 'Часы',
              children: [
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text('Показывать секунды',
                      style: TextStyle(color: p.onBg)),
                  value: s.showClockSeconds,
                  onChanged: (v) =>
                      widget.onUpdateSettings(s.copyWith(showClockSeconds: v)),
                ),
                _label(p, 'Формат времени'),
                PillSelector<ClockFormat>(
                  items: const [
                    (ClockFormat.h24, '24 часа'),
                    (ClockFormat.h12, '12 часов'),
                  ],
                  selected: s.clockFormat,
                  settings: ts,
                  palette: p,
                  onSelect: (v) =>
                      widget.onUpdateSettings(s.copyWith(clockFormat: v)),
                ),
              ],
            ),

            // 3. ИИ-ассистент
            _sectionCard(
              p,
              ts,
              icon: Icons.auto_awesome_outlined,
              title: 'ИИ-ассистент (Gemini API)',
              children: [
                TextFormField(
                  initialValue: s.geminiApiKey,
                  obscureText: _obscureKey,
                  decoration: InputDecoration(
                    labelText: 'Gemini API-ключ',
                    hintText: 'AIza...',
                    border: const OutlineInputBorder(),
                    suffixIcon: IconButton(
                      icon: Icon(_obscureKey
                          ? Icons.visibility
                          : Icons.visibility_off),
                      onPressed: () =>
                          setState(() => _obscureKey = !_obscureKey),
                    ),
                  ),
                  onChanged: (v) => widget
                      .onUpdateSettings(s.copyWith(geminiApiKey: v.trim())),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: _models.any((m) => m.$1 == s.aiModel)
                      ? s.aiModel
                      : _models.first.$1,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Модель Gemini',
                    border: OutlineInputBorder(),
                  ),
                  items: _models
                      .map((m) => DropdownMenuItem(
                            value: m.$1,
                            child: Text(
                              '${m.$1} — ${m.$2}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) {
                      widget.onUpdateSettings(s.copyWith(aiModel: v));
                    }
                  },
                ),
                const SizedBox(height: 12),
                FilledButton.tonalIcon(
                  onPressed: _testingApi ? null : _testGemini,
                  icon: _testingApi
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2))
                      : const Icon(Icons.wifi_tethering, size: 18),
                  label: const Text('Проверить связь'),
                ),
                if (_testResult != null) ...[
                  const SizedBox(height: 8),
                  Text(_testResult!,
                      style: TextStyle(fontSize: 12.5, color: p.muted)),
                ],
                const SizedBox(height: 12),
                _label(p, 'Обращение'),
                PillSelector<String>(
                  items: const [
                    ('ty', 'На «ты»'),
                    ('vy', 'На «вы»'),
                  ],
                  selected: s.aiAddressStyle,
                  settings: ts,
                  palette: p,
                  onSelect: (v) =>
                      widget.onUpdateSettings(s.copyWith(aiAddressStyle: v)),
                ),
              ],
            ),

            // 4. Звонки
            _sectionCard(
              p,
              ts,
              icon: Icons.notifications_active_outlined,
              title: 'Звонки и тайминг',
              children: [
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        initialValue: s.bellStartTime,
                        decoration: const InputDecoration(
                            labelText: '1 урок (ЧЧ:ММ)',
                            border: OutlineInputBorder()),
                        onChanged: (v) => widget
                            .onUpdateSettings(s.copyWith(bellStartTime: v)),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextFormField(
                        initialValue: '${s.lessonDurationMin}',
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                            labelText: 'Урок (мин)',
                            border: OutlineInputBorder()),
                        onChanged: (v) {
                          final n = int.tryParse(v);
                          if (n != null) {
                            widget.onUpdateSettings(
                                s.copyWith(lessonDurationMin: n));
                          }
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                FilledButton.tonal(
                  onPressed: () {
                    widget.onApplyBells(generateBellsFromSettings(s));
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Звонки пересчитаны')),
                    );
                  },
                  child: const Text('Применить звонки к расписанию'),
                ),
              ],
            ),

            // 5. Профиль и сброс
            _sectionCard(
              p,
              ts,
              icon: Icons.person_outline,
              title: 'Профиль и данные',
              children: [
                TextFormField(
                  initialValue: s.appTitle,
                  decoration: const InputDecoration(
                      labelText: 'Название приложения',
                      border: OutlineInputBorder()),
                  onChanged: (v) => widget.onUpdateSettings(
                      s.copyWith(appTitle: v.trim().isEmpty ? 'ClassFlow' : v)),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  initialValue: s.nickname,
                  decoration: const InputDecoration(
                      labelText: 'Ваше имя / никнейм',
                      border: OutlineInputBorder()),
                  onChanged: (v) =>
                      widget.onUpdateSettings(s.copyWith(nickname: v)),
                ),
                const SizedBox(height: 16),
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFFEF4444),
                  ),
                  onPressed: () {
                    showDialog<void>(
                      context: context,
                      builder: (ctx) => AlertDialog(
                        title: const Text('Сбросить все данные?'),
                        content: const Text(
                            'Будут сброшены настройки, темы, расписание, рекорды и история чата.'),
                        actions: [
                          TextButton(
                              onPressed: () => Navigator.pop(ctx),
                              child: const Text('Отмена')),
                          FilledButton(
                            onPressed: () {
                              Navigator.pop(ctx);
                              widget.onResetAll();
                            },
                            child: const Text('Сбросить'),
                          ),
                        ],
                      ),
                    );
                  },
                  icon: const Icon(Icons.restore),
                  label: const Text('Сбросить всё к заводским'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _sectionCard(
    ThemePalette p,
    ThemeSettings ts, {
    required IconData icon,
    required String title,
    required List<Widget> children,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: GlassCard(
        settings: ts,
        palette: p,
        padding: const EdgeInsets.all(kCardPadding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 19, color: p.readableAccent),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w700,
                      color: p.onBg,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ...children,
          ],
        ),
      ),
    );
  }

  Widget _label(ThemePalette p, String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        text,
        style: TextStyle(
            fontSize: 12.5, fontWeight: FontWeight.w600, color: p.muted),
      ),
    );
  }
}
