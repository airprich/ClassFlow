import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'data/default_data.dart';
import 'models/classflow_models.dart';
import 'models/theme_settings.dart';
import 'screens/chat_screen.dart';
import 'screens/games_screen.dart';
import 'screens/home_screen.dart';
import 'screens/schedule_screen.dart';
import 'screens/settings_screen.dart';
import 'screens/themes_screen.dart';
import 'screens/tools_screen.dart';
import 'screens/widgets_screen.dart';
import 'services/storage_service.dart';
import 'utils/app_l10n.dart';
import 'utils/schedule_timer.dart';
import 'utils/theme_helper.dart';
import 'widgets/themed_background.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final storage = StorageService();
  await storage.init();
  final initial = storage.loadSettings();
  await loadCustomFontIfPresent(initial.themeSettings.customFontPath);
  runApp(ClassFlowApp(storage: storage));
}

Future<void> loadCustomFontIfPresent(String path) async {
  if (path.isEmpty) return;
  try {
    final f = File(path);
    if (!await f.exists()) return;
    final bytes = await f.readAsBytes();
    final loader = FontLoader('ClassFlowCustom');
    loader.addFont(Future.value(ByteData.sublistView(bytes)));
    await loader.load();
  } catch (_) {}
}

class ClassFlowApp extends StatefulWidget {
  final StorageService storage;

  const ClassFlowApp({super.key, required this.storage});

  @override
  State<ClassFlowApp> createState() => _ClassFlowAppState();
}

class _ClassFlowAppState extends State<ClassFlowApp>
    with WidgetsBindingObserver {
  static const _widgetChannel = MethodChannel('com.classflow.app/widgets');

  late final ValueNotifier<AppSettings> _settingsNotifier;
  late WeeklySchedule _schedule;
  late List<BellSlot> _bells;
  late List<ChatMessage> _chatMessages;
  late Set<String> _favFormulas;

  TabId _activeTab = TabId.home;
  String _chatInitialPrompt = '';
  DateTime _now = DateTime.now();
  Timer? _clockTimer;
  String _lastBellAlertKey = '';
  String _lastSyncedPhaseKey = '';
  final GlobalKey<NavigatorState> _navKey = GlobalKey<NavigatorState>();
  final GlobalKey<ScaffoldMessengerState> _messengerKey =
      GlobalKey<ScaffoldMessengerState>();

  AppSettings get _settings => _settingsNotifier.value;

  @override
  void initState() {
    super.initState();
    final initial = widget.storage.loadSettings();
    _settingsNotifier = ValueNotifier<AppSettings>(initial);
    _schedule = widget.storage.loadSchedule();
    _bells = widget.storage.loadBells();
    _chatMessages =
        initial.chatSaveHistory ? widget.storage.loadChatHistory() : [];
    _favFormulas = widget.storage.loadFavoriteFormulas();

    WidgetsBinding.instance.addObserver(this);
    _clockTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      final now = DateTime.now();
      final live = computeLiveScheduleStatus(now, _schedule, _bells,
          language: _settings.language);
      final phaseKey =
          '${live.kind.name}|${live.headline}|${live.currentLesson?.number}|${live.nextLesson?.number}';
      if (_lastSyncedPhaseKey.isNotEmpty && _lastSyncedPhaseKey != phaseKey) {
        _syncAndroidWidgets();
      }
      _lastSyncedPhaseKey = phaseKey;
      if (_settings.aiUsageDate != AppSettings.currentDateKey(now)) {
        _updateSettings(_settings.normalizeDailyUsage(now));
      }
      setState(() => _now = now);
      _checkPreBellNotification(now);
    });
    _syncAndroidWidgets();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) {
      final now = DateTime.now();
      if (_settings.aiUsageDate != AppSettings.currentDateKey(now)) {
        _updateSettings(_settings.normalizeDailyUsage(now));
      }
      setState(() => _now = now);
      _syncAndroidWidgets();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _clockTimer?.cancel();
    _settingsNotifier.dispose();
    super.dispose();
  }

  void _checkPreBellNotification(DateTime now) {
    final leadMin = _settings.notifyBeforeBellMin;
    if (leadMin <= 0) return;
    final live = computeLiveScheduleStatus(now, _schedule, _bells,
        language: _settings.language);
    if (live.remainingSeconds <= 0) return;
    if (live.remainingSeconds <= leadMin * 60 &&
        live.remainingSeconds >= leadMin * 60 - 2) {
      final key =
          '${now.year}-${now.month}-${now.day}-${live.headline}-${live.ringLabel}';
      if (_lastBellAlertKey == key) return;
      _lastBellAlertKey = key;
      if (_settings.notifySound) {
        SystemSound.play(SystemSoundType.alert);
      }
      if (_settings.notifyVibration) {
        HapticFeedback.heavyImpact();
      }
      _messengerKey.currentState?.showSnackBar(
        SnackBar(
          content: Text(_settings.l10n.t(
              'Через $leadMin мин: ${live.ringLabel} (${live.headline})',
              'In $leadMin min: ${live.ringLabel} (${live.headline})',
              kk: '$leadMin мин кейін: ${live.ringLabel} (${live.headline})',
              uk: 'Через $leadMin хв: ${live.ringLabel} (${live.headline})')),
          duration: const Duration(seconds: 4),
        ),
      );
    }
  }

  Future<void> _syncAndroidWidgets() async {
    try {
      final schedMap = <String, dynamic>{};
      for (final entry in _schedule.entries) {
        schedMap[entry.key.name] = entry.value.map((e) => e.toJson()).toList();
      }
      final p = activePalette(_settings);
      final themeMap = _settings.themeSettings.toJson()
        ..['appShowRoom'] = _settings.showRoom
        ..['appLanguage'] = _settings.language.name
        ..['appDark'] = p.dark
        ..['appOnBg'] = p.onBg.toARGB32()
        ..['appSurfaceSolid'] = p.surfaceSolid.toARGB32()
        ..['appLessonA'] = p.lessonA.toARGB32()
        ..['appLessonB'] = p.lessonB.toARGB32()
        ..['appBreakA'] = p.breakA.toARGB32()
        ..['appBreakB'] = p.breakB.toARGB32()
        ..['appBeforeA'] = p.beforeA.toARGB32()
        ..['appBeforeB'] = p.beforeB.toARGB32()
        ..['appIdleA'] = p.idleA.toARGB32()
        ..['appIdleB'] = p.idleB.toARGB32();
      await _widgetChannel.invokeMethod<void>('syncData', {
        'scheduleJson': jsonEncode(schedMap),
        'bellsJson': jsonEncode(_bells.map((e) => e.toJson()).toList()),
        'themeJson': jsonEncode(themeMap),
      });
    } catch (_) {
      // Non-fatal
    }
  }

  void _updateSettings(AppSettings next) {
    _settingsNotifier.value = next;
    widget.storage.saveSettings(next);
    if (!next.chatSaveHistory) {
      widget.storage.saveChatHistory([]);
    }
    _syncAndroidWidgets();
  }

  void _updateThemeSettings(ThemeSettings nextTheme) {
    _updateSettings(_settings.copyWith(themeSettings: nextTheme));
  }

  void _updateSchedule(WeeklySchedule next) {
    setState(() => _schedule = next);
    widget.storage.saveSchedule(next);
    _syncAndroidWidgets();
  }

  void _updateBells(List<BellSlot> next) {
    final byNum = <int, BellSlot>{for (final b in next) b.number: b};
    final updatedSchedule = <WeekdayKey, List<LessonItem>>{};
    for (final entry in _schedule.entries) {
      updatedSchedule[entry.key] = entry.value.map((lesson) {
        final match = byNum[lesson.number];
        if (match == null) return lesson;
        return lesson.copyWith(
          startTime: match.startTime,
          endTime: match.endTime,
        );
      }).toList();
    }
    setState(() {
      _bells = next;
      _schedule = updatedSchedule;
    });
    widget.storage.saveBells(next);
    widget.storage.saveSchedule(updatedSchedule);
    _syncAndroidWidgets();
  }

  void _updateMessages(List<ChatMessage> next) {
    setState(() => _chatMessages = next);
    if (_settings.chatSaveHistory) {
      widget.storage.saveChatHistory(next);
    }
  }

  void _toggleFavoriteFormula(String id) {
    final next = Set<String>.from(_favFormulas);
    if (next.contains(id)) {
      next.remove(id);
    } else {
      next.add(id);
    }
    setState(() => _favFormulas = next);
    widget.storage.saveFavoriteFormulas(next);
  }

  void _toggleHomework(WeekdayKey day, String lessonId) {
    final next = Map<WeekdayKey, List<LessonItem>>.from(_schedule);
    final list = (next[day] ?? []).map((e) {
      return e.id == lessonId ? e.copyWith(done: !e.done) : e;
    }).toList();
    next[day] = list;
    _updateSchedule(next);
  }

  Future<void> _resetAll() async {
    await widget.storage.resetAllData();
    _settingsNotifier.value = const AppSettings();
    setState(() {
      _schedule = createDefaultSchedule();
      _bells = List<BellSlot>.from(kDefaultBells);
      _chatMessages = [];
      _favFormulas = {};
      _activeTab = TabId.home;
    });
    _syncAndroidWidgets();
  }

  void _openThemes() {
    _navKey.currentState?.push(
      MaterialPageRoute<void>(
        builder: (_) => ValueListenableBuilder<AppSettings>(
          valueListenable: _settingsNotifier,
          builder: (_, liveSettings, __) => ThemesScreen(
            settings: liveSettings,
            onUpdateTheme: _updateThemeSettings,
            onUpdateSettings: _updateSettings,
          ),
        ),
      ),
    );
  }

  void _openWidgets() {
    _navKey.currentState?.push(
      MaterialPageRoute<void>(
        builder: (_) => ValueListenableBuilder<AppSettings>(
          valueListenable: _settingsNotifier,
          builder: (_, liveSettings, __) => WidgetsScreen(
            settings: liveSettings,
            schedule: _schedule,
            bells: _bells,
            onUpdateTheme: _updateThemeSettings,
          ),
        ),
      ),
    );
  }

  void _openSettings() {
    _navKey.currentState?.push(
      MaterialPageRoute<void>(
        builder: (_) => ValueListenableBuilder<AppSettings>(
          valueListenable: _settingsNotifier,
          builder: (_, liveSettings, __) => SettingsScreen(
            settings: liveSettings,
            storage: widget.storage,
            schedule: _schedule,
            onUpdateSettings: _updateSettings,
            onImportSchedule: _updateSchedule,
            onApplyBells: _updateBells,
            onOpenThemes: _openThemes,
            onOpenWidgets: _openWidgets,
            onResetAll: _resetAll,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final platBright = MediaQuery.platformBrightnessOf(context);
    return ValueListenableBuilder<AppSettings>(
      valueListenable: _settingsNotifier,
      builder: (context, settings, _) {
        final theme = buildAppTheme(settings, platformBrightness: platBright);
        final p = activePalette(settings, platformBrightness: platBright);
        final ts = settings.themeSettings;
        final l = settings.l10n;

        return MaterialApp(
          navigatorKey: _navKey,
          scaffoldMessengerKey: _messengerKey,
          title: settings.appTitle.isEmpty ? 'ClassFlow' : settings.appTitle,
          debugShowCheckedModeBanner: false,
          theme: theme,
          builder: (context, child) {
            final sysScale = MediaQuery.textScalerOf(context).scale(1.0);
            final appScale = textScaleFromSettings(settings);
            final combined = (sysScale * appScale).clamp(0.85, 1.35);
            return MediaQuery(
              data: MediaQuery.of(context).copyWith(
                textScaler: TextScaler.linear(combined),
              ),
              child: child ?? const SizedBox.shrink(),
            );
          },
          home: ThemedBackground(
            settings: ts,
            palette: p,
            child: Scaffold(
              backgroundColor: Colors.transparent,
              appBar: AppBar(
                title: Row(
                  children: [
                    Container(
                      width: 28,
                      height: 28,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: p.accent,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        'CF',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: p.accentFg,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        settings.appTitle.isEmpty
                            ? 'ClassFlow'
                            : settings.appTitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: p.onBg,
                        ),
                      ),
                    ),
                  ],
                ),
                actions: [
                  IconButton(
                    onPressed: _openThemes,
                    tooltip: l.t('Темы', 'Themes'),
                    icon: Icon(Icons.palette_outlined, color: p.onBg),
                  ),
                  IconButton(
                    onPressed: _openWidgets,
                    tooltip: l.t('Виджеты', 'Widgets'),
                    icon: Icon(Icons.widgets_outlined, color: p.onBg),
                  ),
                  IconButton(
                    onPressed: _openSettings,
                    tooltip: l.t('Настройки', 'Settings'),
                    icon: Icon(Icons.settings_outlined, color: p.onBg),
                  ),
                ],
              ),
              body: AnimatedSwitcher(
                duration: ts.animDuration(180),
                child: KeyedSubtree(
                  key: ValueKey(_activeTab),
                  child: switch (_activeTab) {
                    TabId.home => HomeScreen(
                        settings: settings,
                        now: _now,
                        schedule: _schedule,
                        bells: _bells,
                        onNavigateTab: (t) => setState(() => _activeTab = t),
                        onToggleHomework: _toggleHomework,
                      ),
                    TabId.chat => ChatScreen(
                        settings: settings,
                        storage: widget.storage,
                        messages: _chatMessages,
                        onUpdateMessages: _updateMessages,
                        onUpdateSettings: _updateSettings,
                        initialPrompt: _chatInitialPrompt,
                        onClearInitialPrompt: () =>
                            setState(() => _chatInitialPrompt = ''),
                        onOpenSettings: _openSettings,
                      ),
                    TabId.schedule => ScheduleScreen(
                        settings: settings,
                        storage: widget.storage,
                        now: _now,
                        schedule: _schedule,
                        bells: _bells,
                        onUpdateSchedule: _updateSchedule,
                        onUpdateBells: _updateBells,
                        onUpdateSettings: _updateSettings,
                      ),
                    TabId.games => GamesScreen(
                        settings: settings,
                        storage: widget.storage,
                      ),
                    TabId.tools => ToolsScreen(
                        settings: settings,
                        favoriteIds: _favFormulas,
                        onToggleFavorite: _toggleFavoriteFormula,
                        onAskAI: (prompt) => setState(() {
                          _chatInitialPrompt = prompt;
                          _activeTab = TabId.chat;
                        }),
                      ),
                  },
                ),
              ),
              bottomNavigationBar: NavigationBar(
                selectedIndex: _activeTab.index,
                onDestinationSelected: (idx) =>
                    setState(() => _activeTab = TabId.values[idx]),
                labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
                destinations: [
                  NavigationDestination(
                    icon: const Icon(Icons.home_outlined),
                    selectedIcon: const Icon(Icons.home),
                    label: l.t('Главная', 'Home'),
                  ),
                  NavigationDestination(
                    icon: const Icon(Icons.chat_bubble_outline),
                    selectedIcon: const Icon(Icons.chat_bubble),
                    label: l.t('ИИ-Чат', 'AI Chat'),
                  ),
                  NavigationDestination(
                    icon: const Icon(Icons.calendar_today_outlined),
                    selectedIcon: const Icon(Icons.calendar_today),
                    label: l.t('Уроки', 'Schedule'),
                  ),
                  NavigationDestination(
                    icon: const Icon(Icons.sports_esports_outlined),
                    selectedIcon: const Icon(Icons.sports_esports),
                    label: l.t('Игры', 'Games'),
                  ),
                  NavigationDestination(
                    icon: const Icon(Icons.calculate_outlined),
                    selectedIcon: const Icon(Icons.calculate),
                    label: l.t('Формулы', 'Formulas'),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
