import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../data/default_data.dart';
import '../main.dart';
import '../models/classflow_models.dart';
import '../models/theme_settings.dart';
import '../services/ai_service.dart';
import '../services/storage_service.dart';
import '../theme/palettes.dart';
import '../utils/app_l10n.dart';
import '../utils/schedule_timer.dart';
import '../utils/theme_helper.dart';
import '../widgets/app_icon_preview.dart';
import '../widgets/glass_card.dart';
import '../widgets/pill_selector.dart';
import '../widgets/themed_background.dart';

enum _SettingsSection { fonts, home, schedule, notifications, ai, icons, data }

class SettingsScreen extends StatefulWidget {
  final AppSettings settings;
  final StorageService storage;
  final WeeklySchedule schedule;
  final ValueChanged<AppSettings> onUpdateSettings;
  final ValueChanged<WeeklySchedule> onImportSchedule;
  final ValueChanged<List<BellSlot>> onApplyBells;
  final VoidCallback onOpenThemes;
  final VoidCallback onOpenWidgets;
  final VoidCallback onResetAll;

  const SettingsScreen({
    super.key,
    required this.settings,
    required this.storage,
    required this.schedule,
    required this.onUpdateSettings,
    required this.onImportSchedule,
    required this.onApplyBells,
    required this.onOpenThemes,
    required this.onOpenWidgets,
    required this.onResetAll,
  });

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  static const _channel = MethodChannel('com.classflow.app/widgets');

  _SettingsSection? _activeSection;
  bool _testingApi = false;
  bool _loadingModels = false;
  String? _testResult;
  String? _detectHint;
  bool _obscureKey = true;
  int _resetNonce = 0;

  late final TextEditingController _tokenCtrl;
  late final TextEditingController _baseUrlCtrl;
  late final TextEditingController _modelCtrl;
  late final TextEditingController _sysPromptCtrl;
  String _loadedProfileId = '';

  @override
  void initState() {
    super.initState();
    _tokenCtrl = TextEditingController();
    _baseUrlCtrl = TextEditingController();
    _modelCtrl = TextEditingController();
    _sysPromptCtrl = TextEditingController(text: widget.settings.aiSystemPrompt);
    _syncControllersFromProfile();
  }

  @override
  void didUpdateWidget(covariant SettingsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.settings.activeAiProfileId !=
        widget.settings.activeAiProfileId) {
      _syncControllersFromProfile();
    }
  }

  @override
  void dispose() {
    _tokenCtrl.dispose();
    _baseUrlCtrl.dispose();
    _modelCtrl.dispose();
    _sysPromptCtrl.dispose();
    super.dispose();
  }

  Future<void> _syncControllersFromProfile() async {
    final profile = widget.settings.activeAiProfile;
    _loadedProfileId = profile.id;
    _baseUrlCtrl.text = profile.baseUrl;
    _modelCtrl.text = profile.model;
    final token = await widget.storage.getToken(profile.id);
    if (mounted && _loadedProfileId == profile.id) {
      _tokenCtrl.text = token;
      setState(() => _detectHint = null);
    }
  }

  void _updateActiveProfile(AiProfile Function(AiProfile) updater) {
    final cur = widget.settings.activeAiProfile;
    final updated = updater(cur);
    final list = widget.settings.aiProfiles
        .map((p) => p.id == cur.id ? updated : p)
        .toList();
    widget.onUpdateSettings(widget.settings.copyWith(aiProfiles: list));
  }

  Future<void> _onTokenChanged(String value) async {
    final profile = widget.settings.activeAiProfile;
    await widget.storage.saveToken(profile.id, value);
    final det = AiService.detectFromToken(value);
    setState(() => _detectHint = det.hint);
    if (det.provider != null && !det.ambiguous) {
      final newUrl = det.suggestedBaseUrl ?? det.provider!.defaultBaseUrl;
      _baseUrlCtrl.text = newUrl;
      _updateActiveProfile(
          (p) => p.copyWith(provider: det.provider, baseUrl: newUrl));
    }
  }

  Future<void> _selectAppIcon(String iconId) async {
    final l = widget.settings.l10n;
    widget.onUpdateSettings(widget.settings.copyWith(appIconId: iconId));
    try {
      await _channel.invokeMethod<bool>('setAppIcon', {'iconId': iconId});
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(l.t(
                'Иконка обновлена (лаунчер обновит её через пару секунд)',
                'Icon updated (launcher will refresh in a few seconds)')),
          ),
        );
      }
    } catch (_) {}
  }

  Future<void> _addProfileDialog() async {
    final l = widget.settings.l10n;
    final ctrl = TextEditingController();
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l.t('Новый профиль ИИ', 'New AI profile')),
        content: TextField(
          controller: ctrl,
          decoration: InputDecoration(
              labelText: l.t('Название профиля', 'Profile name')),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(l.t('Отмена', 'Cancel'))),
          FilledButton(
            onPressed: () {
              final name = ctrl.text.trim();
              if (name.isEmpty) return;
              final id = 'p-${DateTime.now().millisecondsSinceEpoch}';
              final created = AiProfile(
                id: id,
                name: name,
                provider: AiProviderType.openai,
                baseUrl: AiProviderType.openai.defaultBaseUrl,
                model: '',
              );
              final next = [...widget.settings.aiProfiles, created];
              widget.onUpdateSettings(widget.settings.copyWith(
                aiProfiles: next,
                activeAiProfileId: id,
              ));
              Navigator.pop(ctx);
            },
            child: Text(l.t('Создать', 'Create')),
          ),
        ],
      ),
    );
  }

  Future<void> _deleteCurrentProfile() async {
    if (widget.settings.aiProfiles.length <= 1) return;
    final cur = widget.settings.activeAiProfile;
    await widget.storage.deleteToken(cur.id);
    final next =
        widget.settings.aiProfiles.where((p) => p.id != cur.id).toList();
    widget.onUpdateSettings(widget.settings.copyWith(
      aiProfiles: next,
      activeAiProfileId: next.first.id,
    ));
  }

  Future<void> _pickModelFromApi() async {
    final l = widget.settings.l10n;
    final profile = widget.settings.activeAiProfile;
    setState(() {
      _loadingModels = true;
      _testResult = null;
    });
    try {
      final token = await widget.storage.getToken(profile.id);
      final models = await AiService.fetchModels(profile: profile, token: token);
      if (!mounted) return;
      if (models.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text(l.t('Провайдер вернул пустой список моделей',
                  'Provider returned an empty model list'))),
        );
        return;
      }
      var query = '';
      await showDialog<void>(
        context: context,
        builder: (ctx) => StatefulBuilder(
          builder: (ctx, setLocal) {
            final filtered = models
                .where((m) => m.toLowerCase().contains(query.toLowerCase()))
                .toList();
            return AlertDialog(
              title: Text(l.t('Выбор модели', 'Select model')),
              content: SizedBox(
                width: double.maxFinite,
                height: 360,
                child: Column(
                  children: [
                    TextField(
                      decoration: InputDecoration(
                        hintText: l.t('Поиск модели...', 'Search model...'),
                        prefixIcon: const Icon(Icons.search),
                        isDense: true,
                      ),
                      onChanged: (v) => setLocal(() => query = v),
                    ),
                    const SizedBox(height: 8),
                    Expanded(
                      child: ListView.builder(
                        itemCount: filtered.length,
                        itemBuilder: (_, i) {
                          final m = filtered[i];
                          return ListTile(
                            dense: true,
                            title: Text(m,
                                maxLines: 1, overflow: TextOverflow.ellipsis),
                            onTap: () {
                              _modelCtrl.text = m;
                              _updateActiveProfile((p) => p.copyWith(model: m));
                              Navigator.pop(ctx);
                            },
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                    onPressed: () => Navigator.pop(ctx),
                    child: Text(l.t('Закрыть', 'Close'))),
              ],
            );
          },
        ),
      );
    } catch (e) {
      if (mounted) setState(() => _testResult = e.toString());
    } finally {
      if (mounted) setState(() => _loadingModels = false);
    }
  }

  Future<void> _testConnection() async {
    final profile = widget.settings.activeAiProfile;
    setState(() {
      _testingApi = true;
      _testResult = null;
    });
    try {
      final token = await widget.storage.getToken(profile.id);
      final msg = await AiService.testConnection(profile: profile, token: token);
      if (mounted) setState(() => _testResult = msg);
    } catch (e) {
      if (mounted) setState(() => _testResult = e.toString());
    } finally {
      if (mounted) setState(() => _testingApi = false);
    }
  }

  void _exportSchedule() {
    final l = widget.settings.l10n;
    final map = <String, dynamic>{};
    for (final e in widget.schedule.entries) {
      map[e.key.name] = e.value.map((l) => l.toJson()).toList();
    }
    Clipboard.setData(ClipboardData(text: jsonEncode(map)));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
          content: Text(l.t('Расписание (JSON) скопировано в буфер',
              'Schedule (JSON) copied to clipboard'))),
    );
  }

  void _importScheduleDialog() {
    final l = widget.settings.l10n;
    final ctrl = TextEditingController();
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l.t('Импорт расписания', 'Import schedule')),
        content: TextField(
          controller: ctrl,
          maxLines: 5,
          decoration: InputDecoration(
              hintText: l.t('Вставьте JSON расписания...',
                  'Paste schedule JSON...')),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(l.t('Отмена', 'Cancel'))),
          FilledButton(
            onPressed: () {
              try {
                final decoded =
                    jsonDecode(ctrl.text.trim()) as Map<String, dynamic>;
                final next = <WeekdayKey, List<LessonItem>>{};
                for (final day in WeekdayKey.values) {
                  final list = decoded[day.name];
                  if (list is List) {
                    next[day] = list
                        .map((e) =>
                            LessonItem.fromJson(e as Map<String, dynamic>))
                        .toList();
                  } else {
                    next[day] = [];
                  }
                }
                widget.onImportSchedule(next);
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                      content: Text(l.t('Расписание импортировано',
                          'Schedule imported'))),
                );
              } catch (_) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                      content: Text(
                          l.t('Неверный формат JSON', 'Invalid JSON format'))),
                );
              }
            },
            child: Text(l.t('Импортировать', 'Import')),
          ),
        ],
      ),
    );
  }

  String _sectionTitle(_SettingsSection? sec, AppL10n l) {
    return switch (sec) {
      null => l.t('Настройки', 'Settings'),
      _SettingsSection.fonts => l.t('Шрифты', 'Fonts'),
      _SettingsSection.home => l.t('Главный экран и часы', 'Home & Clock'),
      _SettingsSection.schedule => l.t('Расписание и звонки', 'Schedule & Bells'),
      _SettingsSection.notifications => l.t('Уведомления о звонке', 'Bell Notifications'),
      _SettingsSection.ai => l.t('ИИ-ассистент и чат', 'AI Assistant & Chat'),
      _SettingsSection.icons => l.t('Иконка приложения', 'App Icon'),
      _SettingsSection.data => l.t('Профиль и данные', 'Profile & Data'),
    };
  }

  @override
  Widget build(BuildContext context) {
    final p = activePalette(widget.settings,
        platformBrightness: MediaQuery.platformBrightnessOf(context));
    final s = widget.settings;
    final ts = s.themeSettings;
    final l = s.l10n;

    return PopScope(
      canPop: _activeSection == null,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _activeSection != null) {
          setState(() => _activeSection = null);
        }
      },
      child: ThemedBackground(
        settings: ts,
        palette: p,
        child: Scaffold(
          backgroundColor: Colors.transparent,
          appBar: AppBar(
            leading: _activeSection != null
                ? IconButton(
                    icon: const Icon(Icons.arrow_back),
                    onPressed: () => setState(() => _activeSection = null),
                  )
                : null,
            title: Text(_sectionTitle(_activeSection, l)),
          ),
          body: AnimatedSwitcher(
            duration: ts.animDuration(160),
            child: _activeSection == null
                ? _buildMenu(p, ts, s)
                : _buildSectionBody(p, ts, s),
          ),
        ),
      ),
    );
  }

  Widget _buildMenu(ThemePalette p, ThemeSettings ts, AppSettings s) {
    final l = s.l10n;
    final themeName = themeList
        .firstWhere((t) => t.id == ts.themeId, orElse: () => themeList.first)
        .name;
    final iconName = kAppIcons
        .firstWhere((i) => i.id == s.appIconId, orElse: () => kAppIcons.first)
        .name;

    final items = [
      (
        Icons.palette_outlined,
        l.t('Внешний вид и карточки', 'Appearance & Cards'),
        l.t('Тема ($themeName), цвет, скругление',
            'Theme ($themeName), accent, radius',
            kk: 'Тақырып ($themeName), түс, дөңгелектеу',
            uk: 'Тема ($themeName), колір, заокруглення'),
        widget.onOpenThemes,
      ),
      (
        Icons.font_download_outlined,
        l.t('Шрифты', 'Fonts'),
        ts.font == ThemeFontChoice.custom && ts.customFontName.isNotEmpty
            ? l.t('Свой: ${ts.customFontName}', 'Custom: ${ts.customFontName}',
                kk: 'Өз қарпі: ${ts.customFontName}',
                uk: 'Свій: ${ts.customFontName}')
            : l.t('${ts.font.label} · свои .ttf / .otf',
                '${ts.font.label} · custom .ttf / .otf',
                kk: '${ts.font.label} · өз .ttf / .otf',
                uk: '${ts.font.label} · свої .ttf / .otf'),
        () => setState(() => _activeSection = _SettingsSection.fonts),
      ),
      (
        Icons.widgets_outlined,
        l.t('Виджеты рабочего стола', 'Home Screen Widgets'),
        l.t('Стиль (${ts.widgetStyle.label}), размер, прозрачность',
            'Style (${ts.widgetStyle.label}), size, opacity',
            kk: 'Стиль (${ts.widgetStyle.label}), өлшем, мөлдірлік',
            uk: 'Стиль (${ts.widgetStyle.label}), розмір, прозорість'),
        widget.onOpenWidgets,
      ),
      (
        Icons.app_shortcut_outlined,
        l.t('Иконка приложения', 'App Icon'),
        l.t('5 стилей, включая Новогоднюю ($iconName)',
            '5 styles, including New Year ($iconName)',
            kk: 'Жаңа жылдықты қоса алғанда 5 стиль ($iconName)',
            uk: '5 стилів, включно з Новорічною ($iconName)'),
        () => setState(() => _activeSection = _SettingsSection.icons),
      ),
      (
        Icons.access_time,
        l.t('Главный экран и часы', 'Home & Clock'),
        l.t('Секунды, формат 12/24, вид таймера, контраст',
            'Seconds, 12/24h format, timer style, contrast'),
        () => setState(() => _activeSection = _SettingsSection.home),
      ),
      (
        Icons.calendar_today_outlined,
        l.t('Расписание и звонки', 'Schedule & Bells'),
        l.t('Длительность урока, учебные дни, кабинет',
            'Lesson duration, study days, room'),
        () => setState(() => _activeSection = _SettingsSection.schedule),
      ),
      (
        Icons.notifications_active_outlined,
        l.t('Уведомления о звонке', 'Bell Notifications'),
        l.t('Предупреждение, звук, вибрация',
            'Pre-bell alert, sound, vibration'),
        () => setState(() => _activeSection = _SettingsSection.notifications),
      ),
      (
        Icons.auto_awesome_outlined,
        l.t('ИИ-ассистент и чат', 'AI Assistant & Chat'),
        l.t('Провайдеры (OpenAI/Anthropic/Gemini), токены, чат',
            'Providers (OpenAI/Anthropic/Gemini), tokens, chat'),
        () => setState(() => _activeSection = _SettingsSection.ai),
      ),
      (
        Icons.storage_outlined,
        l.t('Профиль и данные', 'Profile & Data'),
        l.t('Имя, экспорт/импорт расписания, сброс',
            'Name, export/import schedule, reset'),
        () => setState(() => _activeSection = _SettingsSection.data),
      ),
    ];

    return ListView(
      key: const ValueKey('menu'),
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: GlassCard(
            settings: ts,
            palette: p,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.translate_rounded, color: p.accent, size: 20),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        l.t('Язык интерфейса / Language',
                            'Language / Язык интерфейса'),
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: p.onBg,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: AppLanguage.values.map((lang) {
                    final selected = s.language == lang;
                    return ChoiceChip(
                      label: Text(lang.label),
                      selected: selected,
                      onSelected: (_) => widget.onUpdateSettings(
                        s.copyWith(language: lang),
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
        ),
        ...items.map((item) {
        return Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: GlassCard(
            settings: ts,
            palette: p,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            onTap: item.$4,
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: p.accent.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(ts.radiusValue(12)),
                  ),
                  child: Icon(item.$1, color: p.readableAccent, size: 22),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.$2,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: p.onBg),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        item.$3,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 12, color: p.muted),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Icon(Icons.chevron_right, color: p.muted),
              ],
            ),
          ),
        );
      }),
      ],
    );
  }

  Widget _buildSectionBody(ThemePalette p, ThemeSettings ts, AppSettings s) {
    return ListView(
      key: ValueKey(_activeSection),
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
      children: switch (_activeSection!) {
        _SettingsSection.fonts => [_buildFontsSection(p, ts, s)],
        _SettingsSection.icons => [_buildIconsSection(p, ts, s)],
        _SettingsSection.home => [_buildHomeSection(p, ts, s)],
        _SettingsSection.schedule => [_buildScheduleSection(p, ts, s)],
        _SettingsSection.notifications => [_buildNotifSection(p, ts, s)],
        _SettingsSection.ai => [
            _buildAiSection(p, ts, s),
            _buildChatSection(p, ts, s),
          ],
        _SettingsSection.data => [_buildDataSection(p, ts, s)],
      },
    );
  }

  Future<void> _pickCustomFont(AppSettings s, ThemeSettings ts) async {
    try {
      final res =
          await _channel.invokeMethod<Map<dynamic, dynamic>>('pickFontFile');
      if (res == null) return;
      final path = (res['path'] ?? '').toString();
      final name = (res['name'] ?? '').toString();
      if (path.isEmpty) return;
      await loadCustomFontIfPresent(path);
      widget.onUpdateSettings(
        s.copyWith(
          themeSettings: ts.copyWith(
            font: ThemeFontChoice.custom,
            customFontPath: path,
            customFontName: name,
          ),
        ),
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Шрифт «$name» загружен')),
        );
      }
    } on PlatformException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.message ?? 'Не удалось загрузить шрифт')),
        );
      }
    }
  }

  Widget _buildFontsSection(ThemePalette p, ThemeSettings ts, AppSettings s) {
    final l = s.l10n;
    final activeFamily = fontFamilyFor(ts);
    final activeFontName =
        ts.font == ThemeFontChoice.custom && ts.customFontName.isNotEmpty
            ? ts.customFontName
            : ts.font.label;
    final builtInFonts = ThemeFontChoice.values
        .where((f) => f != ThemeFontChoice.custom)
        .toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        GlassCard(
          settings: ts,
          palette: p,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l.t('Предпросмотр · $activeFontName',
                    'Preview · $activeFontName',
                    kk: 'Алдын ала қарау · $activeFontName',
                    uk: 'Попередній перегляд · $activeFontName'),
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: p.muted,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                l.t('Алгебра · 08:30 – 09:15', 'Algebra · 08:30 – 09:15'),
                style: TextStyle(
                  fontFamily: activeFamily,
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: p.onBg,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                l.t(
                  'Съешь ещё этих мягких французских булок, да выпей чаю. 1234567890',
                  'The quick brown fox jumps over the lazy dog. 1234567890',
                ),
                style: TextStyle(
                  fontFamily: activeFamily,
                  fontSize: 13,
                  color: p.muted,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        GlassCard(
          settings: ts,
          palette: p,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l.t('Встроенные шрифты', 'Built-in fonts'),
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: p.onBg,
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  ...builtInFonts.map((f) {
                    return ChoiceChip(
                      label: Text(f.label),
                      selected: ts.font == f,
                      onSelected: (_) => widget.onUpdateSettings(
                        s.copyWith(themeSettings: ts.copyWith(font: f)),
                      ),
                    );
                  }),
                  if (ts.customFontPath.isNotEmpty)
                    ChoiceChip(
                      label: Text(ts.customFontName.isNotEmpty
                          ? ts.customFontName
                          : l.t('Свой (.ttf / .otf)', 'Custom (.ttf / .otf)')),
                      selected: ts.font == ThemeFontChoice.custom,
                      onSelected: (_) => widget.onUpdateSettings(
                        s.copyWith(
                          themeSettings:
                              ts.copyWith(font: ThemeFontChoice.custom),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              Text(
                l.t('Свой шрифт (.ttf / .otf)', 'Custom font (.ttf / .otf)'),
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: p.onBg,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                l.t(
                  'Выберите файл шрифта из памяти устройства — он сохранится в приложении и не зависит от выбранной темы.',
                  'Pick a font file from device storage — it is saved in the app and stays independent from the selected theme.',
                ),
                style: TextStyle(fontSize: 12, color: p.muted),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  FilledButton.tonalIcon(
                    onPressed: () => _pickCustomFont(s, ts),
                    icon: const Icon(Icons.upload_file_outlined),
                    label: Text(ts.customFontPath.isEmpty
                        ? l.t('Загрузить .ttf / .otf', 'Load .ttf / .otf')
                        : l.t('Заменить шрифт', 'Replace font')),
                  ),
                  if (ts.customFontPath.isNotEmpty)
                    OutlinedButton.icon(
                      onPressed: () => widget.onUpdateSettings(
                        s.copyWith(
                          themeSettings: ts.copyWith(
                            font: ts.font == ThemeFontChoice.custom
                                ? ThemeFontChoice.sans
                                : ts.font,
                            customFontPath: '',
                            customFontName: '',
                          ),
                        ),
                      ),
                      icon: const Icon(Icons.delete_outline),
                      label: Text(l.t('Удалить свой', 'Remove custom')),
                    ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildIconsSection(ThemePalette p, ThemeSettings ts, AppSettings s) {
    final l = s.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l.t('Выберите стиль иконки на рабочем столе Android',
              'Choose the Android home screen icon style'),
          style: TextStyle(fontSize: 13, color: p.muted),
        ),
        const SizedBox(height: 12),
        ...kAppIcons.map((meta) {
          final selected = s.appIconId == meta.id;
          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: GlassCard(
              settings: ts,
              palette: p,
              borderColor: selected ? p.accent : null,
              padding: const EdgeInsets.all(14),
              onTap: () => _selectAppIcon(meta.id),
              child: Row(
                children: [
                  AppIconPreview(meta: meta, size: 54),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          meta.name,
                          style: TextStyle(
                              fontSize: 15.5,
                              fontWeight: FontWeight.w700,
                              color: p.onBg),
                        ),
                        Text(
                          meta.subtitle,
                          style: TextStyle(fontSize: 12.5, color: p.muted),
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    selected
                        ? Icons.check_circle
                        : Icons.radio_button_unchecked,
                    color: selected ? p.readableAccent : p.muted,
                  ),
                ],
              ),
            ),
          );
        }),
      ],
    );
  }

  Widget _buildHomeSection(ThemePalette p, ThemeSettings ts, AppSettings s) {
    final l = s.l10n;
    return _sectionCard(
      p,
      ts,
      icon: Icons.home_outlined,
      title: l.t('Главный экран и часы', 'Home & Clock'),
      children: [
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(l.t('Секунды на часах', 'Show clock seconds'),
              style: TextStyle(color: p.onBg)),
          value: s.showClockSeconds,
          onChanged: (v) =>
              widget.onUpdateSettings(s.copyWith(showClockSeconds: v)),
        ),
        _label(p, l.t('Формат времени', 'Time format')),
        PillSelector<ClockFormat>(
          items: [
            (ClockFormat.h24, l.t('24 часа', '24h')),
            (ClockFormat.h12, l.t('12 часов', '12h')),
          ],
          selected: s.clockFormat,
          settings: ts,
          palette: p,
          onSelect: (v) => widget.onUpdateSettings(s.copyWith(clockFormat: v)),
        ),
        const SizedBox(height: 12),
        _label(p, l.t('Вид таймера', 'Timer style')),
        PillSelector<TimerStyle>(
          items: [
            (TimerStyle.circle, l.t('Круг', 'Circle')),
            (TimerStyle.bar, l.t('Полоса', 'Bar')),
          ],
          selected: s.timerStyle,
          settings: ts,
          palette: p,
          onSelect: (v) => widget.onUpdateSettings(s.copyWith(timerStyle: v)),
        ),
        const SizedBox(height: 8),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(l.t('Повышенный контраст', 'High contrast'),
              style: TextStyle(color: p.onBg)),
          value: s.highContrast,
          onChanged: (v) =>
              widget.onUpdateSettings(s.copyWith(highContrast: v)),
        ),
      ],
    );
  }

  Widget _buildScheduleSection(
      ThemePalette p, ThemeSettings ts, AppSettings s) {
    final l = s.l10n;
    return _sectionCard(
      p,
      ts,
      icon: Icons.calendar_today_outlined,
      title: l.t('Расписание и звонки', 'Schedule & Bells'),
      children: [
        Row(
          children: [
            Expanded(
              child: TextFormField(
                key: ValueKey('bell-$_resetNonce'),
                initialValue: s.bellStartTime,
                decoration: InputDecoration(
                    labelText: l.t('1 урок (ЧЧ:ММ)', '1st class (HH:MM)')),
                onChanged: (v) =>
                    widget.onUpdateSettings(s.copyWith(bellStartTime: v)),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: TextFormField(
                key: ValueKey('dur-$_resetNonce'),
                initialValue: '${s.lessonDurationMin}',
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                    labelText: l.t('Урок (мин)', 'Class (min)')),
                onChanged: (v) {
                  final n = int.tryParse(v);
                  if (n != null && n >= 15 && n <= 90) {
                    widget.onUpdateSettings(s.copyWith(lessonDurationMin: n));
                  }
                },
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        TextFormField(
          key: ValueKey('brk-$_resetNonce'),
          initialValue: '${s.breakDurationMin}',
          keyboardType: TextInputType.number,
          decoration: InputDecoration(
              labelText: l.t('Перемена (мин)', 'Break (min)')),
          onChanged: (v) {
            final n = int.tryParse(v);
            if (n != null && n >= 5 && n <= 60) {
              widget.onUpdateSettings(s.copyWith(breakDurationMin: n));
            }
          },
        ),
        const SizedBox(height: 12),
        _label(p, l.t('Учебные дни недели', 'Study days')),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: kWeekdays.map((wd) {
            final active = s.studyDays.contains(wd.key);
            return FilterChip(
              label: Text(l.weekdayShort(wd.key)),
              selected: active,
              onSelected: (sel) {
                final next = List<WeekdayKey>.from(s.studyDays);
                if (sel && !next.contains(wd.key)) {
                  next.add(wd.key);
                } else if (!sel && next.length > 1) {
                  next.remove(wd.key);
                }
                widget.onUpdateSettings(s.copyWith(studyDays: next));
              },
            );
          }).toList(),
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(l.t('Показывать кабинет', 'Show room'),
              style: TextStyle(color: p.onBg)),
          value: s.showRoom,
          onChanged: (v) => widget.onUpdateSettings(s.copyWith(showRoom: v)),
        ),
        FilledButton.tonal(
          onPressed: () {
            widget.onApplyBells(generateBellsFromSettings(s));
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                  content: Text(l.t(
                'Звонки применены ко всем дням недели',
                'Bells applied to all weekdays',
                kk: 'Қоңыраулар аптаның барлық күндеріне қолданылды',
                uk: 'Дзвінки застосовано до всіх днів тижня',
              ))),
            );
          },
          child: Text(l.t('Применить звонки к расписанию',
              'Apply bells to schedule')),
        ),
      ],
    );
  }

  Widget _buildNotifSection(ThemePalette p, ThemeSettings ts, AppSettings s) {
    final l = s.l10n;
    return _sectionCard(
      p,
      ts,
      icon: Icons.notifications_active_outlined,
      title: l.t('Уведомления о звонке', 'Bell Notifications'),
      children: [
        _label(p, l.t('Предупреждать заранее', 'Remind in advance')),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [0, 1, 2, 3, 5, 10].map((min) {
            return ChoiceChip(
              label: Text(min == 0
                  ? l.t('Выкл', 'Off')
                  : l.t('$min мин', '$min min',
                      kk: '$min мин', uk: '$min хв')),
              selected: s.notifyBeforeBellMin == min,
              onSelected: (_) =>
                  widget.onUpdateSettings(s.copyWith(notifyBeforeBellMin: min)),
            );
          }).toList(),
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(l.t('Звук', 'Sound'), style: TextStyle(color: p.onBg)),
          value: s.notifySound,
          onChanged: (v) => widget.onUpdateSettings(s.copyWith(notifySound: v)),
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(l.t('Вибрация', 'Vibration'),
              style: TextStyle(color: p.onBg)),
          value: s.notifyVibration,
          onChanged: (v) =>
              widget.onUpdateSettings(s.copyWith(notifyVibration: v)),
        ),
      ],
    );
  }

  Widget _buildAiSection(ThemePalette p, ThemeSettings ts, AppSettings s) {
    final l = s.l10n;
    final profile = s.activeAiProfile;
    return _sectionCard(
      p,
      ts,
      icon: Icons.auto_awesome_outlined,
      title: l.t('Подключение ИИ', 'AI Connection'),
      children: [
        Row(
          children: [
            Expanded(
              child: DropdownButtonFormField<String>(
                initialValue: profile.id,
                isExpanded: true,
                decoration: InputDecoration(
                    labelText: l.t('Профиль подключения', 'Connection profile')),
                items: s.aiProfiles
                    .map((pr) => DropdownMenuItem(
                          value: pr.id,
                          child: Text(pr.name,
                              maxLines: 1, overflow: TextOverflow.ellipsis),
                        ))
                    .toList(),
                onChanged: (id) {
                  if (id != null) {
                    widget.onUpdateSettings(s.copyWith(activeAiProfileId: id));
                  }
                },
              ),
            ),
            const SizedBox(width: 6),
            IconButton.outlined(
              onPressed: _addProfileDialog,
              tooltip: l.t('Добавить профиль', 'Add profile'),
              icon: const Icon(Icons.add),
            ),
            if (s.aiProfiles.length > 1)
              IconButton.outlined(
                onPressed: _deleteCurrentProfile,
                tooltip: l.t('Удалить профиль', 'Delete profile'),
                icon: const Icon(Icons.delete_outline),
              ),
          ],
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _tokenCtrl,
          obscureText: _obscureKey,
          decoration: InputDecoration(
            labelText: l.t('API-токен (хранится защищённо)',
                'API token (stored securely)'),
            hintText: profile.provider == AiProviderType.gemini
                ? l.t('Пусто = встроенный токен Gemini',
                    'Empty = built-in Gemini token',
                    kk: 'Бос = кіріктірілген Gemini токені',
                    uk: 'Порожньо = вбудований токен Gemini')
                : 'AIza... / sk-... / gsk_...',
            suffixIcon: IconButton(
              icon: Icon(_obscureKey ? Icons.visibility : Icons.visibility_off),
              onPressed: () => setState(() => _obscureKey = !_obscureKey),
            ),
          ),
          onChanged: _onTokenChanged,
        ),
        if (_tokenCtrl.text.trim().isEmpty &&
            profile.provider == AiProviderType.gemini) ...[
          const SizedBox(height: 6),
          Text(
            l.t(
              'Используется встроенный токен Gemini. Чтобы подключить свою модель или другой сервис — введите свой токен и выберите провайдера.',
              'Using built-in Gemini token. Enter your own token & provider to use a custom model.',
              kk: 'Кіріктірілген Gemini токені қолданылуда. Өз моделіңіз үшін токеныңызды енгізіңіз.',
              uk: 'Використовується вбудований токен Gemini. Для своєї моделі введіть власний токен.',
            ),
            style: TextStyle(fontSize: 11.5, color: p.muted),
          ),
        ],
        if (_detectHint != null) ...[
          const SizedBox(height: 6),
          Text(_detectHint!,
              style: TextStyle(fontSize: 12, color: p.readableAccent)),
        ],
        const SizedBox(height: 12),
        _label(p, l.t('Формат API провайдера', 'Provider API format')),
        PillSelector<AiProviderType>(
          items: AiProviderType.values
              .map((e) => (
                    e,
                    e == AiProviderType.openai
                        ? l.t('OpenAI-совм.', 'OpenAI-compat.')
                        : e.label
                  ))
              .toList(),
          selected: profile.provider,
          settings: ts,
          palette: p,
          onSelect: (prov) {
            _baseUrlCtrl.text = prov.defaultBaseUrl;
            _updateActiveProfile(
                (pr) => pr.copyWith(provider: prov, baseUrl: prov.defaultBaseUrl));
          },
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _baseUrlCtrl,
          decoration: InputDecoration(
            labelText: l.t('Base URL (можно локальный сервер)',
                'Base URL (or local server)'),
            hintText: 'https://api.openai.com/v1',
          ),
          onChanged: (v) =>
              _updateActiveProfile((pr) => pr.copyWith(baseUrl: v.trim())),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _modelCtrl,
                decoration: InputDecoration(
                  labelText: l.t('Модель', 'Model'),
                  hintText: 'gpt-4o-mini / claude...',
                ),
                onChanged: (v) =>
                    _updateActiveProfile((pr) => pr.copyWith(model: v.trim())),
              ),
            ),
            const SizedBox(width: 8),
            FilledButton.tonalIcon(
              onPressed: _loadingModels ? null : _pickModelFromApi,
              icon: _loadingModels
                  ? const SizedBox(
                      width: 15,
                      height: 15,
                      child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.list_alt, size: 18),
              label: Text(l.t('Список', 'List')),
            ),
          ],
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _sysPromptCtrl,
          maxLines: 3,
          decoration: InputDecoration(
              labelText: l.t('Системный промпт', 'System prompt')),
          onChanged: (v) =>
              widget.onUpdateSettings(s.copyWith(aiSystemPrompt: v)),
        ),
        const SizedBox(height: 12),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            _label(p, 'Temperature'),
            Text(s.aiTemperature.toStringAsFixed(1),
                style: TextStyle(
                    fontWeight: FontWeight.w700, color: p.readableAccent)),
          ],
        ),
        Slider(
          value: s.aiTemperature,
          min: 0.0,
          max: 1.5,
          divisions: 15,
          onChanged: (v) =>
              widget.onUpdateSettings(s.copyWith(aiTemperature: v)),
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            _label(p, l.t('Макс. токенов ответа', 'Max output tokens')),
            Text('${s.aiMaxTokens}',
                style: TextStyle(
                    fontWeight: FontWeight.w700, color: p.readableAccent)),
          ],
        ),
        Slider(
          value: s.aiMaxTokens.toDouble(),
          min: 256,
          max: 8192,
          divisions: 31,
          onChanged: (v) =>
              widget.onUpdateSettings(s.copyWith(aiMaxTokens: v.round())),
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            _label(p, l.t('Длина контекста (сообщений)', 'Context length (messages)')),
            Text('${s.aiContextLength}',
                style: TextStyle(
                    fontWeight: FontWeight.w700, color: p.readableAccent)),
          ],
        ),
        Slider(
          value: s.aiContextLength.toDouble(),
          min: 2,
          max: 30,
          divisions: 14,
          onChanged: (v) =>
              widget.onUpdateSettings(s.copyWith(aiContextLength: v.round())),
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(l.t('Потоковый вывод (Streaming)', 'Streaming output'),
              style: TextStyle(color: p.onBg)),
          value: s.aiStreaming,
          onChanged: (v) => widget.onUpdateSettings(s.copyWith(aiStreaming: v)),
        ),
        _label(p, l.t('Обращение', 'Tone')),
        PillSelector<String>(
          items: [
            ('ty', l.t('На «ты»', 'Casual')),
            ('vy', l.t('На «вы»', 'Formal')),
          ],
          selected: s.aiAddressStyle,
          settings: ts,
          palette: p,
          onSelect: (v) =>
              widget.onUpdateSettings(s.copyWith(aiAddressStyle: v)),
        ),
        const SizedBox(height: 12),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            _label(
              p,
              l.t('Дневной лимит сообщений', 'Daily message limit',
                  kk: 'Күндік хабарлама лимиті', uk: 'Денний ліміт повідомлень'),
            ),
            Text(
              _tokenCtrl.text.trim().isNotEmpty ||
                      profile.baseUrl.trim().startsWith('http://')
                  ? l.t('Без лимита (свой ключ)', 'Unlimited (custom key)',
                      kk: 'Шексіз (өз кілті)', uk: 'Без ліміту (свій ключ)')
                  : '${s.usedAiToday} / ${AppSettings.kBuiltInDailyLimit}',
              style: TextStyle(
                  fontWeight: FontWeight.w700, color: p.readableAccent),
            ),
          ],
        ),
        if (_tokenCtrl.text.trim().isEmpty &&
            !profile.baseUrl.trim().startsWith('http://'))
          Text(
            l.t(
              'Для встроенного ключа действует фиксированный лимит 20 сообщений в день. Чтобы снять его — вставьте свой API-токен выше.',
              'Built-in key has a fixed 20 messages/day limit. Paste your own API token above to remove it.',
              kk: 'Кіріктірілген кілтте күніне 20 хабарлама шектеуі бар. Оны алып тастау үшін жоғарыда өз токеніңізді енгізіңіз.',
              uk: 'Для вбудованого ключа діє фіксований ліміт 20 повідомлень на день. Вставте власний API-токен вище, щоб зняти його.',
            ),
            style: TextStyle(fontSize: 11.5, color: p.muted),
          ),
        const SizedBox(height: 12),
        FilledButton.tonalIcon(
          onPressed: _testingApi ? null : _testConnection,
          icon: _testingApi
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2))
              : const Icon(Icons.wifi_tethering, size: 18),
          label: Text(l.t('Проверить связь', 'Test connection')),
        ),
        if (_testResult != null) ...[
          const SizedBox(height: 8),
          Text(_testResult!, style: TextStyle(fontSize: 12.5, color: p.muted)),
        ],
      ],
    );
  }

  Widget _buildChatSection(ThemePalette p, ThemeSettings ts, AppSettings s) {
    final l = s.l10n;
    return _sectionCard(
      p,
      ts,
      icon: Icons.chat_bubble_outline,
      title: l.t('Чат', 'Chat'),
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            _label(p, l.t('Размер шрифта в чате', 'Chat font size')),
            Text('${s.chatFontSize.round()} sp',
                style: TextStyle(
                    fontWeight: FontWeight.w700, color: p.readableAccent)),
          ],
        ),
        Slider(
          value: s.chatFontSize,
          min: 12.0,
          max: 20.0,
          divisions: 8,
          onChanged: (v) =>
              widget.onUpdateSettings(s.copyWith(chatFontSize: v)),
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(l.t('Отправка по Enter', 'Send on Enter'),
              style: TextStyle(color: p.onBg)),
          value: s.chatSendOnEnter,
          onChanged: (v) =>
              widget.onUpdateSettings(s.copyWith(chatSendOnEnter: v)),
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(l.t('Сохранять историю чата', 'Save chat history'),
              style: TextStyle(color: p.onBg)),
          value: s.chatSaveHistory,
          onChanged: (v) =>
              widget.onUpdateSettings(s.copyWith(chatSaveHistory: v)),
        ),
      ],
    );
  }

  Widget _buildDataSection(ThemePalette p, ThemeSettings ts, AppSettings s) {
    final l = s.l10n;
    return _sectionCard(
      p,
      ts,
      icon: Icons.storage_outlined,
      title: l.t('Профиль и данные', 'Profile & Data'),
      children: [
        TextFormField(
          key: ValueKey('title-$_resetNonce'),
          initialValue: s.appTitle,
          decoration: InputDecoration(
              labelText: l.t('Название приложения', 'App title')),
          onChanged: (v) => widget.onUpdateSettings(
              s.copyWith(appTitle: v.trim().isEmpty ? 'ClassFlow' : v)),
        ),
        const SizedBox(height: 12),
        TextFormField(
          key: ValueKey('nick-$_resetNonce'),
          initialValue: s.nickname,
          decoration: InputDecoration(
              labelText: l.t('Ваше имя / никнейм', 'Your name / nickname')),
          onChanged: (v) => widget.onUpdateSettings(s.copyWith(nickname: v)),
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: _exportSchedule,
                icon: const Icon(Icons.upload_outlined, size: 18),
                label: Text(l.t('Экспорт', 'Export')),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: _importScheduleDialog,
                icon: const Icon(Icons.download_outlined, size: 18),
                label: Text(l.t('Импорт', 'Import')),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              foregroundColor: const Color(0xFFEF4444),
            ),
            onPressed: () {
              showDialog<void>(
                context: context,
                builder: (ctx) => AlertDialog(
                  title: Text(l.t('Сбросить все настройки и данные?',
                      'Reset all settings and data?')),
                  content: Text(l.t(
                      'Будут сброшены темы, расписание, токены, рекорды и история чата.',
                      'Themes, schedule, tokens, high scores and chat history will be reset.')),
                  actions: [
                    TextButton(
                        onPressed: () => Navigator.pop(ctx),
                        child: Text(l.t('Отмена', 'Cancel'))),
                    FilledButton(
                      onPressed: () {
                        Navigator.pop(ctx);
                        widget.onResetAll();
                        setState(() {
                          _resetNonce++;
                          _sysPromptCtrl.text =
                              const AppSettings().aiSystemPrompt;
                        });
                        _syncControllersFromProfile();
                      },
                      child: Text(l.t('Сбросить', 'Reset')),
                    ),
                  ],
                ),
              );
            },
            icon: const Icon(Icons.restore),
            label: Text(l.t('Сбросить настройки', 'Reset settings')),
          ),
        ),
      ],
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
