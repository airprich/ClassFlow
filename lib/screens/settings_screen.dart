import 'package:flutter/material.dart';
import '../models/classflow_models.dart';
import '../services/gemini_service.dart';
import '../utils/schedule_timer.dart';
import '../utils/theme_helper.dart';

class SettingsScreen extends StatefulWidget {
  final AppSettings settings;
  final ValueChanged<AppSettings> onUpdateSettings;
  final ValueChanged<List<BellSlot>> onApplyBells;
  final VoidCallback onResetAll;

  const SettingsScreen({
    super.key,
    required this.settings,
    required this.onUpdateSettings,
    required this.onApplyBells,
    required this.onResetAll,
  });

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _testingApi = false;
  String? _testResult;
  bool _obscureKey = true;

  static const _accents = [
    ('Фиолетовый', '#DA6EFF'),
    ('Красный', '#FF3B3B'),
    ('Изумрудный', '#10B981'),
    ('Синий', '#3B82F6'),
    ('Оранжевый', '#F59E0B'),
  ];

  static const _models = [
    ('gemini-2.5-flash', 'Быстрая и умная · Free Tier'),
    ('gemini-2.5-flash-lite', 'Лёгкая и экономичная'),
    ('gemini-2.5-pro', 'Сложные задачи и рассуждения'),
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
    final p = ClassFlowPalette.fromSettings(widget.settings);
    final s = widget.settings;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
      children: [
        Text(
          'Настройки ClassFlow',
          style: TextStyle(
              fontSize: 20, fontWeight: FontWeight.w700, color: p.textPrimary),
        ),
        const SizedBox(height: 12),

        // 1. Внешний вид
        _sectionCard(
          p,
          icon: Icons.palette_outlined,
          title: 'Внешний вид и карточки',
          children: [
            _label(p, 'Тема оформления'),
            SegmentedButton<ThemeModeOption>(
              segments: const [
                ButtonSegment(value: ThemeModeOption.dark, label: Text('Тёмная')),
                ButtonSegment(value: ThemeModeOption.amoled, label: Text('AMOLED')),
                ButtonSegment(value: ThemeModeOption.light, label: Text('Светлая')),
              ],
              selected: {s.theme},
              onSelectionChanged: (v) =>
                  widget.onUpdateSettings(s.copyWith(theme: v.first)),
            ),
            const SizedBox(height: 12),
            _label(p, 'Акцентный цвет'),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _accents.map((a) {
                final color = ClassFlowPalette.parseHex(a.$2);
                final selected =
                    s.accentColor.toUpperCase() == a.$2.toUpperCase();
                return ChoiceChip(
                  label: Text(a.$1),
                  avatar: CircleAvatar(backgroundColor: color, radius: 8),
                  selected: selected,
                  onSelected: (_) =>
                      widget.onUpdateSettings(s.copyWith(accentColor: a.$2)),
                );
              }).toList(),
            ),
            const SizedBox(height: 12),
            _label(p, 'Плотность карточек'),
            SegmentedButton<CardDensity>(
              segments: const [
                ButtonSegment(value: CardDensity.compact, label: Text('Компакт')),
                ButtonSegment(value: CardDensity.normal, label: Text('Обычная')),
                ButtonSegment(value: CardDensity.spacious, label: Text('Простор')),
              ],
              selected: {s.cardDensity},
              onSelectionChanged: (v) =>
                  widget.onUpdateSettings(s.copyWith(cardDensity: v.first)),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Повышенный контраст'),
              value: s.highContrast,
              onChanged: (v) =>
                  widget.onUpdateSettings(s.copyWith(highContrast: v)),
            ),
          ],
        ),

        // 2. Главная и часы
        _sectionCard(
          p,
          icon: Icons.home_outlined,
          title: 'Главная и часы',
          children: [
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Показывать часы'),
              value: s.homeBlocks.clock,
              onChanged: (v) => widget.onUpdateSettings(
                s.copyWith(homeBlocks: s.homeBlocks.copyWith(clock: v)),
              ),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Таймер до звонка'),
              value: s.homeBlocks.countdown,
              onChanged: (v) => widget.onUpdateSettings(
                s.copyWith(homeBlocks: s.homeBlocks.copyWith(countdown: v)),
              ),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Список уроков сегодня'),
              value: s.homeBlocks.lessons,
              onChanged: (v) => widget.onUpdateSettings(
                s.copyWith(homeBlocks: s.homeBlocks.copyWith(lessons: v)),
              ),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Домашние задания'),
              value: s.homeBlocks.homework,
              onChanged: (v) => widget.onUpdateSettings(
                s.copyWith(homeBlocks: s.homeBlocks.copyWith(homework: v)),
              ),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Показывать секунды'),
              value: s.showClockSeconds,
              onChanged: (v) =>
                  widget.onUpdateSettings(s.copyWith(showClockSeconds: v)),
            ),
            _label(p, 'Формат времени'),
            SegmentedButton<ClockFormat>(
              segments: const [
                ButtonSegment(value: ClockFormat.h24, label: Text('24 часа')),
                ButtonSegment(value: ClockFormat.h12, label: Text('12 часов')),
              ],
              selected: {s.clockFormat},
              onSelectionChanged: (v) =>
                  widget.onUpdateSettings(s.copyWith(clockFormat: v.first)),
            ),
          ],
        ),

        // 3. ИИ-ассистент
        _sectionCard(
          p,
          icon: Icons.auto_awesome_outlined,
          title: 'ИИ-ассистент (Gemini API)',
          children: [
            TextFormField(
              initialValue: s.geminiApiKey,
              obscureText: _obscureKey,
              decoration: InputDecoration(
                labelText: 'Gemini API-ключ (Google AI Studio)',
                hintText: 'AIza...',
                border: const OutlineInputBorder(),
                suffixIcon: IconButton(
                  icon: Icon(
                      _obscureKey ? Icons.visibility : Icons.visibility_off),
                  onPressed: () => setState(() => _obscureKey = !_obscureKey),
                ),
              ),
              onChanged: (v) =>
                  widget.onUpdateSettings(s.copyWith(geminiApiKey: v.trim())),
            ),
            const SizedBox(height: 10),
            DropdownButtonFormField<String>(
              value: _models.any((m) => m.$1 == s.aiModel)
                  ? s.aiModel
                  : _models.first.$1,
              decoration: const InputDecoration(
                labelText: 'Модель Gemini',
                border: OutlineInputBorder(),
              ),
              items: _models
                  .map((m) => DropdownMenuItem(
                        value: m.$1,
                        child: Text('${m.$1} — ${m.$2}',
                            overflow: TextOverflow.ellipsis),
                      ))
                  .toList(),
              onChanged: (v) {
                if (v != null) {
                  widget.onUpdateSettings(s.copyWith(aiModel: v));
                }
              },
            ),
            const SizedBox(height: 10),
            Row(
              children: [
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
              ],
            ),
            if (_testResult != null) ...[
              const SizedBox(height: 8),
              Text(_testResult!,
                  style: TextStyle(fontSize: 12.5, color: p.textSecondary)),
            ],
            const SizedBox(height: 10),
            _label(p, 'Обращение'),
            SegmentedButton<String>(
              segments: const [
                ButtonSegment(value: 'ty', label: Text('На «ты»')),
                ButtonSegment(value: 'vy', label: Text('На «вы»')),
              ],
              selected: {s.aiAddressStyle},
              onSelectionChanged: (v) =>
                  widget.onUpdateSettings(s.copyWith(aiAddressStyle: v.first)),
            ),
          ],
        ),

        // 4. Звонки
        _sectionCard(
          p,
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
                    onChanged: (v) =>
                        widget.onUpdateSettings(s.copyWith(bellStartTime: v)),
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
            const SizedBox(height: 10),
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

        // 5. Кнопка босса
        _sectionCard(
          p,
          icon: Icons.visibility_off_outlined,
          title: 'Кнопка босса (маскировка)',
          children: [
            SegmentedButton<BossContentType>(
              segments: const [
                ButtonSegment(
                    value: BossContentType.history, label: Text('История')),
                ButtonSegment(
                    value: BossContentType.physics, label: Text('Физика')),
                ButtonSegment(
                    value: BossContentType.english, label: Text('Eng')),
                ButtonSegment(
                    value: BossContentType.custom, label: Text('Свой')),
              ],
              selected: {s.bossContent},
              onSelectionChanged: (v) =>
                  widget.onUpdateSettings(s.copyWith(bossContent: v.first)),
            ),
            if (s.bossContent == BossContentType.custom) ...[
              const SizedBox(height: 10),
              TextFormField(
                initialValue: s.bossCustomTitle,
                decoration: const InputDecoration(
                    labelText: 'Заголовок конспекта',
                    border: OutlineInputBorder()),
                onChanged: (v) =>
                    widget.onUpdateSettings(s.copyWith(bossCustomTitle: v)),
              ),
              const SizedBox(height: 8),
              TextFormField(
                initialValue: s.bossCustomText,
                maxLines: 3,
                decoration: const InputDecoration(
                    labelText: 'Текст конспекта',
                    border: OutlineInputBorder()),
                onChanged: (v) =>
                    widget.onUpdateSettings(s.copyWith(bossCustomText: v)),
              ),
            ],
          ],
        ),

        // 6. Профиль и сброс
        _sectionCard(
          p,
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
            const SizedBox(height: 10),
            TextFormField(
              initialValue: s.nickname,
              decoration: const InputDecoration(
                  labelText: 'Ваше имя / никнейм',
                  border: OutlineInputBorder()),
              onChanged: (v) =>
                  widget.onUpdateSettings(s.copyWith(nickname: v)),
            ),
            const SizedBox(height: 14),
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
                        'Будут сброшены настройки, расписание, рекорды и история чата.'),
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
    );
  }

  Widget _sectionCard(
    ClassFlowPalette p, {
    required IconData icon,
    required String title,
    required List<Widget> children,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(icon, size: 19, color: p.accent),
                  const SizedBox(width: 8),
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w600,
                      color: p.textPrimary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              ...children,
            ],
          ),
        ),
      ),
    );
  }

  Widget _label(ClassFlowPalette p, String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text(
        text,
        style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            color: p.textSecondary),
      ),
    );
  }
}
