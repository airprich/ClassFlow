import 'dart:convert';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../data/default_data.dart';
import '../models/classflow_models.dart';

class StorageService {
  static const String kSettingsKey = 'classflow_settings_v1';
  static const String kScheduleKey = 'classflow_schedule_v1';
  static const String kBellsKey = 'classflow_bells_v1';
  static const String kChatHistoryKey = 'classflow_chat_history_v1';
  static const String kFavFormulasKey = 'classflow_fav_formulas_v1';
  static const String k2048BestKey = 'classflow_2048_best_v1';
  static const String k2048StateKey = 'classflow_2048_state_v1';
  static const String kMinesBestKey = 'classflow_mines_best_v1';
  static const String kGamesMutedKey = 'classflow_games_muted_v1';
  static const String _kTokenPrefix = 'classflow_ai_token_';

  /// Last token read/write error, if any, so the UI can report it.
  String? lastTokenError;

  late final SharedPreferences _prefs;
  final FlutterSecureStorage _secure = const FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
  );

  Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
    await _migrateLegacyToken();
  }

  Future<void> _migrateLegacyToken() async {
    try {
      final raw = _prefs.getString(kSettingsKey);
      if (raw == null || raw.isEmpty) return;
      final map = jsonDecode(raw) as Map<String, dynamic>;
      final legacyKey = (map['geminiApiKey'] as String?)?.trim() ?? '';
      if (legacyKey.isNotEmpty) {
        final existing = await getToken('default');
        if (existing.isEmpty) {
          await saveToken('default', legacyKey);
        }
        map.remove('geminiApiKey');
        await _prefs.setString(kSettingsKey, jsonEncode(map));
      }
    } catch (_) {}
  }

  Future<String> getToken(String profileId) async {
    try {
      lastTokenError = null;
      return (await _secure.read(key: '$_kTokenPrefix$profileId')) ?? '';
    } catch (_) {
      lastTokenError = 'Не удалось прочитать токен, введите его заново';
      return '';
    }
  }

  Future<void> saveToken(String profileId, String token) async {
    try {
      lastTokenError = null;
      final t = token.trim();
      if (t.isEmpty) {
        await _secure.delete(key: '$_kTokenPrefix$profileId');
      } else {
        await _secure.write(key: '$_kTokenPrefix$profileId', value: t);
      }
    } catch (_) {
      lastTokenError = 'Не удалось сохранить токен';
    }
  }

  Future<void> deleteToken(String profileId) async {
    try {
      await _secure.delete(key: '$_kTokenPrefix$profileId');
    } catch (_) {}
  }

  AppSettings loadSettings() {
    try {
      final raw = _prefs.getString(kSettingsKey);
      if (raw == null || raw.isEmpty) return const AppSettings().normalizeDailyUsage();
      return AppSettings.fromJson(jsonDecode(raw) as Map<String, dynamic>)
          .normalizeDailyUsage();
    } catch (_) {
      return const AppSettings().normalizeDailyUsage();
    }
  }

  Future<void> saveSettings(AppSettings settings) async {
    await _prefs.setString(kSettingsKey, settings.toRawJson());
  }

  WeeklySchedule loadSchedule() {
    try {
      final raw = _prefs.getString(kScheduleKey);
      if (raw == null || raw.isEmpty) return createDefaultSchedule();
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      final result = <WeekdayKey, List<LessonItem>>{};
      for (final day in WeekdayKey.values) {
        final list = decoded[day.name];
        if (list is List) {
          result[day] = list
              .map((e) => LessonItem.fromJson(e as Map<String, dynamic>))
              .toList();
        } else {
          result[day] = [];
        }
      }
      return result;
    } catch (_) {
      return createDefaultSchedule();
    }
  }

  Future<void> saveSchedule(WeeklySchedule schedule) async {
    final map = <String, dynamic>{};
    for (final entry in schedule.entries) {
      map[entry.key.name] = entry.value.map((e) => e.toJson()).toList();
    }
    await _prefs.setString(kScheduleKey, jsonEncode(map));
  }

  List<BellSlot> loadBells() {
    try {
      final raw = _prefs.getString(kBellsKey);
      if (raw == null || raw.isEmpty) return List<BellSlot>.from(kDefaultBells);
      final list = jsonDecode(raw) as List<dynamic>;
      if (list.isEmpty) return List<BellSlot>.from(kDefaultBells);
      return list
          .map((e) => BellSlot.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (_) {
      return List<BellSlot>.from(kDefaultBells);
    }
  }

  Future<void> saveBells(List<BellSlot> bells) async {
    await _prefs.setString(
      kBellsKey,
      jsonEncode(bells.map((e) => e.toJson()).toList()),
    );
  }

  List<ChatMessage> loadChatHistory() {
    try {
      final raw = _prefs.getString(kChatHistoryKey);
      if (raw == null || raw.isEmpty) return [];
      final list = jsonDecode(raw) as List<dynamic>;
      return list
          .map((e) => ChatMessage.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> saveChatHistory(List<ChatMessage> messages) async {
    final trimmed = messages.length > 80
        ? messages.sublist(messages.length - 80)
        : messages;
    await _prefs.setString(
      kChatHistoryKey,
      jsonEncode(trimmed.map((e) => e.toJson()).toList()),
    );
  }

  Set<String> loadFavoriteFormulas() {
    return (_prefs.getStringList(kFavFormulasKey) ?? []).toSet();
  }

  Future<void> saveFavoriteFormulas(Set<String> ids) async {
    await _prefs.setStringList(kFavFormulasKey, ids.toList());
  }

  int load2048Best() => _prefs.getInt(k2048BestKey) ?? 0;
  Future<void> save2048Best(int score) => _prefs.setInt(k2048BestKey, score);

  String? load2048State() => _prefs.getString(k2048StateKey);
  Future<void> save2048State(String? json) async {
    if (json == null) {
      await _prefs.remove(k2048StateKey);
    } else {
      await _prefs.setString(k2048StateKey, json);
    }
  }

  int? loadMinesBest(MinesweeperDifficulty diff) {
    final key = '${kMinesBestKey}_${diff.name}';
    return _prefs.getInt(key);
  }

  Future<void> saveMinesBest(MinesweeperDifficulty diff, int seconds) async {
    final key = '${kMinesBestKey}_${diff.name}';
    await _prefs.setInt(key, seconds);
  }

  bool loadGamesMuted() => _prefs.getBool(kGamesMutedKey) ?? false;
  Future<void> saveGamesMuted(bool muted) =>
      _prefs.setBool(kGamesMutedKey, muted);

  int loadReactionBest() => _prefs.getInt('classflow_reaction_best_v1') ?? 0;
  Future<void> saveReactionBest(int ms) =>
      _prefs.setInt('classflow_reaction_best_v1', ms);

  int loadMemoryBest(int pairs) =>
      _prefs.getInt('classflow_memory_best_${pairs}_v1') ?? 0;
  Future<void> saveMemoryBest(int pairs, int moves) =>
      _prefs.setInt('classflow_memory_best_${pairs}_v1', moves);

  int loadMathBest() => _prefs.getInt('classflow_math_best_v1') ?? 0;
  Future<void> saveMathBest(int score) =>
      _prefs.setInt('classflow_math_best_v1', score);

  int loadTttWins() => _prefs.getInt('classflow_ttt_wins_v1') ?? 0;
  Future<void> saveTttWins(int wins) =>
      _prefs.setInt('classflow_ttt_wins_v1', wins);

  Future<void> resetAllData() async {
    await _prefs.clear();
    try {
      await _secure.deleteAll();
    } catch (_) {}
  }
}
