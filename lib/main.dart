import 'dart:async';
import 'package:flutter/material.dart';
import 'data/default_data.dart';
import 'models/classflow_models.dart';
import 'screens/chat_screen.dart';
import 'screens/games_screen.dart';
import 'screens/home_screen.dart';
import 'screens/schedule_screen.dart';
import 'screens/settings_screen.dart';
import 'screens/tools_screen.dart';
import 'services/storage_service.dart';
import 'utils/theme_helper.dart';
import 'widgets/boss_mode_overlay.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final storage = StorageService();
  await storage.init();
  runApp(ClassFlowApp(storage: storage));
}

class ClassFlowApp extends StatefulWidget {
  final StorageService storage;

  const ClassFlowApp({super.key, required this.storage});

  @override
  State<ClassFlowApp> createState() => _ClassFlowAppState();
}

class _ClassFlowAppState extends State<ClassFlowApp> {
  late AppSettings _settings;
  late WeeklySchedule _schedule;
  late List<BellSlot> _bells;
  late List<ChatMessage> _chatMessages;
  late Set<String> _favFormulas;

  TabId _activeTab = TabId.home;
  bool _bossMode = false;
  String _chatInitialPrompt = '';
  DateTime _now = DateTime.now();
  Timer? _clockTimer;

  @override
  void initState() {
    super.initState();
    _settings = widget.storage.loadSettings();
    _schedule = widget.storage.loadSchedule();
    _bells = widget.storage.loadBells();
    _chatMessages = widget.storage.loadChatHistory();
    _favFormulas = widget.storage.loadFavoriteFormulas();

    _clockTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _now = DateTime.now());
    });
  }

  @override
  void dispose() {
    _clockTimer?.cancel();
    super.dispose();
  }

  void _updateSettings(AppSettings next) {
    setState(() => _settings = next);
    widget.storage.saveSettings(next);
  }

  void _updateSchedule(WeeklySchedule next) {
    setState(() => _schedule = next);
    widget.storage.saveSchedule(next);
  }

  void _updateBells(List<BellSlot> next) {
    setState(() => _bells = next);
    widget.storage.saveBells(next);
  }

  void _updateMessages(List<ChatMessage> next) {
    setState(() => _chatMessages = next);
    widget.storage.saveChatHistory(next);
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
    setState(() {
      _settings = const AppSettings();
      _schedule = createDefaultSchedule();
      _bells = List<BellSlot>.from(kDefaultBells);
      _chatMessages = [];
      _favFormulas = {};
      _activeTab = TabId.home;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = buildAppTheme(_settings);
    final p = ClassFlowPalette.fromSettings(_settings);

    return MaterialApp(
      title: _settings.appTitle.isEmpty ? 'ClassFlow' : _settings.appTitle,
      debugShowCheckedModeBanner: false,
      theme: theme,
      builder: (context, child) {
        return MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: TextScaler.linear(textScaleFromSettings(_settings)),
          ),
          child: child ?? const SizedBox.shrink(),
        );
      },
      home: Stack(
        children: [
          Scaffold(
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
                  Text(
                    _settings.appTitle.isEmpty ? 'ClassFlow' : _settings.appTitle,
                    style: const TextStyle(
                        fontSize: 18, fontWeight: FontWeight.w700),
                  ),
                ],
              ),
              actions: [
                IconButton(
                  onPressed: () => setState(() => _bossMode = true),
                  tooltip: 'Кнопка босса (скрыть экран)',
                  icon: const Icon(Icons.visibility_off_outlined),
                ),
              ],
            ),
            body: IndexedStack(
              index: _activeTab.index,
              children: [
                HomeScreen(
                  settings: _settings,
                  now: _now,
                  schedule: _schedule,
                  bells: _bells,
                  onNavigateTab: (t) => setState(() => _activeTab = t),
                  onToggleHomework: _toggleHomework,
                ),
                ChatScreen(
                  settings: _settings,
                  messages: _chatMessages,
                  onUpdateMessages: _updateMessages,
                  initialPrompt: _chatInitialPrompt,
                  onClearInitialPrompt: () =>
                      setState(() => _chatInitialPrompt = ''),
                  onOpenSettings: () =>
                      setState(() => _activeTab = TabId.settings),
                ),
                ScheduleScreen(
                  settings: _settings,
                  now: _now,
                  schedule: _schedule,
                  bells: _bells,
                  onUpdateSchedule: _updateSchedule,
                  onUpdateBells: _updateBells,
                ),
                GamesScreen(
                  settings: _settings,
                  storage: widget.storage,
                ),
                ToolsScreen(
                  settings: _settings,
                  favoriteIds: _favFormulas,
                  onToggleFavorite: _toggleFavoriteFormula,
                  onAskAI: (prompt) => setState(() {
                    _chatInitialPrompt = prompt;
                    _activeTab = TabId.chat;
                  }),
                ),
                SettingsScreen(
                  settings: _settings,
                  onUpdateSettings: _updateSettings,
                  onApplyBells: _updateBells,
                  onResetAll: _resetAll,
                ),
              ],
            ),
            bottomNavigationBar: NavigationBar(
              selectedIndex: _activeTab.index,
              onDestinationSelected: (idx) =>
                  setState(() => _activeTab = TabId.values[idx]),
              labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
              destinations: const [
                NavigationDestination(
                  icon: Icon(Icons.home_outlined),
                  selectedIcon: Icon(Icons.home),
                  label: 'Главная',
                ),
                NavigationDestination(
                  icon: Icon(Icons.chat_bubble_outline),
                  selectedIcon: Icon(Icons.chat_bubble),
                  label: 'ИИ-Чат',
                ),
                NavigationDestination(
                  icon: Icon(Icons.calendar_today_outlined),
                  selectedIcon: Icon(Icons.calendar_today),
                  label: 'Уроки',
                ),
                NavigationDestination(
                  icon: Icon(Icons.sports_esports_outlined),
                  selectedIcon: Icon(Icons.sports_esports),
                  label: 'Игры',
                ),
                NavigationDestination(
                  icon: Icon(Icons.calculate_outlined),
                  selectedIcon: Icon(Icons.calculate),
                  label: 'Формулы',
                ),
                NavigationDestination(
                  icon: Icon(Icons.settings_outlined),
                  selectedIcon: Icon(Icons.settings),
                  label: 'Ещё',
                ),
              ],
            ),
          ),
          if (_bossMode)
            BossModeOverlay(
              defaultContent: _settings.bossContent,
              customTitle: _settings.bossCustomTitle,
              customText: _settings.bossCustomText,
              onClose: () => setState(() => _bossMode = false),
            ),
        ],
      ),
    );
  }
}
