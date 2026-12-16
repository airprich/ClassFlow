import 'dart:convert';
import 'theme_settings.dart';

enum TabId { home, chat, schedule, games, tools }

enum WeekdayKey { mon, tue, wed, thu, fri, sat }

enum TextSizeOption { small, normal, large }

enum ClockFormat { h24, h12 }

enum TimerStyle { circle, bar }

enum MinesweeperDifficulty { easy, medium }

enum FormulaSubject { algebra, geometry, physics }

extension FormulaSubjectExt on FormulaSubject {
  String get label {
    switch (this) {
      case FormulaSubject.algebra:
        return 'Алгебра';
      case FormulaSubject.geometry:
        return 'Геометрия';
      case FormulaSubject.physics:
        return 'Физика';
    }
  }
}

class AppSettings {
  final ThemeSettings themeSettings;
  final TextSizeOption textSize;
  final bool highContrast;

  // Главный экран
  final bool showClockSeconds;
  final ClockFormat clockFormat;
  final TimerStyle timerStyle;

  // ИИ
  final String geminiApiKey;
  final String aiModel;
  final String aiSystemPrompt;
  final double aiTemperature;
  final String aiAddressStyle; // 'ty' | 'vy'
  final String aiResponseLength; // 'short' | 'medium' | 'long'

  // Расписание
  final String bellStartTime;
  final int lessonDurationMin;
  final int breakDurationMin;
  final int longBreakDurationMin;
  final int longBreakAfterLesson;
  final int lessonsPerDay;
  final List<WeekdayKey> studyDays;
  final bool showRoom;

  // Уведомления
  final int notifyBeforeBellMin; // 0 = выкл, 1..15
  final bool notifySound;
  final bool notifyVibration;

  final String appTitle;
  final String nickname;

  const AppSettings({
    this.themeSettings = const ThemeSettings(),
    this.textSize = TextSizeOption.normal,
    this.highContrast = false,
    this.showClockSeconds = true,
    this.clockFormat = ClockFormat.h24,
    this.timerStyle = TimerStyle.circle,
    this.geminiApiKey = '',
    this.aiModel = 'gemini-2.5-flash',
    this.aiSystemPrompt =
        'Ты — дружелюбный и точный школьный репетитор в приложении ClassFlow. Отвечай на русском языке, если не попросили перевод на другой язык. Объясняй решения задач понятно и пошагово, структурируй текст краткими абзацами и списками.',
    this.aiTemperature = 0.7,
    this.aiAddressStyle = 'ty',
    this.aiResponseLength = 'medium',
    this.bellStartTime = '08:30',
    this.lessonDurationMin = 45,
    this.breakDurationMin = 10,
    this.longBreakDurationMin = 20,
    this.longBreakAfterLesson = 3,
    this.lessonsPerDay = 7,
    this.studyDays = const [
      WeekdayKey.mon,
      WeekdayKey.tue,
      WeekdayKey.wed,
      WeekdayKey.thu,
      WeekdayKey.fri,
      WeekdayKey.sat,
    ],
    this.showRoom = true,
    this.notifyBeforeBellMin = 0,
    this.notifySound = true,
    this.notifyVibration = true,
    this.appTitle = 'ClassFlow',
    this.nickname = '',
  });

  AppSettings copyWith({
    ThemeSettings? themeSettings,
    TextSizeOption? textSize,
    bool? highContrast,
    bool? showClockSeconds,
    ClockFormat? clockFormat,
    TimerStyle? timerStyle,
    String? geminiApiKey,
    String? aiModel,
    String? aiSystemPrompt,
    double? aiTemperature,
    String? aiAddressStyle,
    String? aiResponseLength,
    String? bellStartTime,
    int? lessonDurationMin,
    int? breakDurationMin,
    int? longBreakDurationMin,
    int? longBreakAfterLesson,
    int? lessonsPerDay,
    List<WeekdayKey>? studyDays,
    bool? showRoom,
    int? notifyBeforeBellMin,
    bool? notifySound,
    bool? notifyVibration,
    String? appTitle,
    String? nickname,
  }) {
    return AppSettings(
      themeSettings: themeSettings ?? this.themeSettings,
      textSize: textSize ?? this.textSize,
      highContrast: highContrast ?? this.highContrast,
      showClockSeconds: showClockSeconds ?? this.showClockSeconds,
      clockFormat: clockFormat ?? this.clockFormat,
      timerStyle: timerStyle ?? this.timerStyle,
      geminiApiKey: geminiApiKey ?? this.geminiApiKey,
      aiModel: aiModel ?? this.aiModel,
      aiSystemPrompt: aiSystemPrompt ?? this.aiSystemPrompt,
      aiTemperature: aiTemperature ?? this.aiTemperature,
      aiAddressStyle: aiAddressStyle ?? this.aiAddressStyle,
      aiResponseLength: aiResponseLength ?? this.aiResponseLength,
      bellStartTime: bellStartTime ?? this.bellStartTime,
      lessonDurationMin: lessonDurationMin ?? this.lessonDurationMin,
      breakDurationMin: breakDurationMin ?? this.breakDurationMin,
      longBreakDurationMin: longBreakDurationMin ?? this.longBreakDurationMin,
      longBreakAfterLesson: longBreakAfterLesson ?? this.longBreakAfterLesson,
      lessonsPerDay: lessonsPerDay ?? this.lessonsPerDay,
      studyDays: studyDays ?? this.studyDays,
      showRoom: showRoom ?? this.showRoom,
      notifyBeforeBellMin: notifyBeforeBellMin ?? this.notifyBeforeBellMin,
      notifySound: notifySound ?? this.notifySound,
      notifyVibration: notifyVibration ?? this.notifyVibration,
      appTitle: appTitle ?? this.appTitle,
      nickname: nickname ?? this.nickname,
    );
  }

  Map<String, dynamic> toJson() => {
        'themeSettings': themeSettings.toJson(),
        'textSize': textSize.name,
        'highContrast': highContrast,
        'showClockSeconds': showClockSeconds,
        'clockFormat': clockFormat.name,
        'timerStyle': timerStyle.name,
        'geminiApiKey': geminiApiKey,
        'aiModel': aiModel,
        'aiSystemPrompt': aiSystemPrompt,
        'aiTemperature': aiTemperature,
        'aiAddressStyle': aiAddressStyle,
        'aiResponseLength': aiResponseLength,
        'bellStartTime': bellStartTime,
        'lessonDurationMin': lessonDurationMin,
        'breakDurationMin': breakDurationMin,
        'longBreakDurationMin': longBreakDurationMin,
        'longBreakAfterLesson': longBreakAfterLesson,
        'lessonsPerDay': lessonsPerDay,
        'studyDays': studyDays.map((e) => e.name).toList(),
        'showRoom': showRoom,
        'notifyBeforeBellMin': notifyBeforeBellMin,
        'notifySound': notifySound,
        'notifyVibration': notifyVibration,
        'appTitle': appTitle,
        'nickname': nickname,
      };

  factory AppSettings.fromJson(Map<String, dynamic> json) {
    const defaults = AppSettings();
    T parseEnum<T extends Enum>(List<T> values, String? name, T fallback) {
      if (name == null) return fallback;
      for (final v in values) {
        if (v.name == name) return v;
      }
      return fallback;
    }

    ThemeSettings ts = ThemeSettings.fromJson(
      json['themeSettings'] is Map<String, dynamic>
          ? json['themeSettings'] as Map<String, dynamic>
          : null,
    );
    if (json['themeSettings'] == null && json['theme'] is String) {
      final legacyTheme = json['theme'] as String;
      ts = ts.copyWith(themeId: legacyTheme == 'light' ? 'minimal' : 'midnight');
    }

    List<WeekdayKey> parsedDays = defaults.studyDays;
    if (json['studyDays'] is List) {
      final list = (json['studyDays'] as List)
          .whereType<String>()
          .map((n) => WeekdayKey.values.where((d) => d.name == n).firstOrNull)
          .whereType<WeekdayKey>()
          .toList();
      if (list.isNotEmpty) parsedDays = list;
    }

    return AppSettings(
      themeSettings: ts,
      textSize: parseEnum(TextSizeOption.values, json['textSize'] as String?, defaults.textSize),
      highContrast: json['highContrast'] as bool? ?? defaults.highContrast,
      showClockSeconds: json['showClockSeconds'] as bool? ?? defaults.showClockSeconds,
      clockFormat: parseEnum(ClockFormat.values, json['clockFormat'] as String?, defaults.clockFormat),
      timerStyle: parseEnum(TimerStyle.values, json['timerStyle'] as String?, defaults.timerStyle),
      geminiApiKey: (json['geminiApiKey'] as String?) ?? defaults.geminiApiKey,
      aiModel: (json['aiModel'] as String?) ?? defaults.aiModel,
      aiSystemPrompt: (json['aiSystemPrompt'] as String?) ?? defaults.aiSystemPrompt,
      aiTemperature: (json['aiTemperature'] as num?)?.toDouble() ?? defaults.aiTemperature,
      aiAddressStyle: (json['aiAddressStyle'] as String?) ?? defaults.aiAddressStyle,
      aiResponseLength: (json['aiResponseLength'] as String?) ?? defaults.aiResponseLength,
      bellStartTime: (json['bellStartTime'] as String?) ?? defaults.bellStartTime,
      lessonDurationMin: ((json['lessonDurationMin'] as num?)?.toInt() ?? defaults.lessonDurationMin).clamp(15, 90),
      breakDurationMin: ((json['breakDurationMin'] as num?)?.toInt() ?? defaults.breakDurationMin).clamp(5, 60),
      longBreakDurationMin: ((json['longBreakDurationMin'] as num?)?.toInt() ?? defaults.longBreakDurationMin).clamp(5, 60),
      longBreakAfterLesson: ((json['longBreakAfterLesson'] as num?)?.toInt() ?? defaults.longBreakAfterLesson).clamp(1, 12),
      lessonsPerDay: ((json['lessonsPerDay'] as num?)?.toInt() ?? defaults.lessonsPerDay).clamp(1, 12),
      studyDays: parsedDays,
      showRoom: json['showRoom'] as bool? ?? defaults.showRoom,
      notifyBeforeBellMin: ((json['notifyBeforeBellMin'] as num?)?.toInt() ?? defaults.notifyBeforeBellMin).clamp(0, 15),
      notifySound: json['notifySound'] as bool? ?? defaults.notifySound,
      notifyVibration: json['notifyVibration'] as bool? ?? defaults.notifyVibration,
      appTitle: (json['appTitle'] as String?) ?? defaults.appTitle,
      nickname: (json['nickname'] as String?) ?? defaults.nickname,
    );
  }

  String toRawJson() => jsonEncode(toJson());
}

class ChatImageAttachment {
  final String mimeType;
  final String data;

  const ChatImageAttachment({required this.mimeType, required this.data});

  Map<String, dynamic> toJson() => {'mimeType': mimeType, 'data': data};

  factory ChatImageAttachment.fromJson(Map<String, dynamic> json) =>
      ChatImageAttachment(
        mimeType: json['mimeType'] as String? ?? 'image/jpeg',
        data: json['data'] as String? ?? '',
      );
}

enum ChatRole { user, assistant, error }

class ChatMessage {
  final String id;
  final ChatRole role;
  final String text;
  final ChatImageAttachment? image;
  final int timestamp;

  const ChatMessage({
    required this.id,
    required this.role,
    required this.text,
    this.image,
    required this.timestamp,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'role': role.name,
        'text': text,
        if (image != null) 'image': image!.toJson(),
        'timestamp': timestamp,
      };

  factory ChatMessage.fromJson(Map<String, dynamic> json) {
    final roleStr = json['role'] as String? ?? 'user';
    final role = ChatRole.values.firstWhere(
      (r) => r.name == roleStr,
      orElse: () => ChatRole.user,
    );
    return ChatMessage(
      id: json['id'] as String? ?? '',
      role: role,
      text: json['text'] as String? ?? '',
      image: json['image'] != null
          ? ChatImageAttachment.fromJson(json['image'] as Map<String, dynamic>)
          : null,
      timestamp: (json['timestamp'] as num?)?.toInt() ?? 0,
    );
  }
}

class LessonItem {
  final String id;
  final int number;
  final String startTime;
  final String endTime;
  final String subject;
  final String room;
  final String homework;
  final bool done;

  const LessonItem({
    required this.id,
    required this.number,
    required this.startTime,
    required this.endTime,
    required this.subject,
    this.room = '',
    this.homework = '',
    this.done = false,
  });

  LessonItem copyWith({
    String? id,
    int? number,
    String? startTime,
    String? endTime,
    String? subject,
    String? room,
    String? homework,
    bool? done,
  }) {
    return LessonItem(
      id: id ?? this.id,
      number: number ?? this.number,
      startTime: startTime ?? this.startTime,
      endTime: endTime ?? this.endTime,
      subject: subject ?? this.subject,
      room: room ?? this.room,
      homework: homework ?? this.homework,
      done: done ?? this.done,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'number': number,
        'startTime': startTime,
        'endTime': endTime,
        'subject': subject,
        'room': room,
        'homework': homework,
        'done': done,
      };

  factory LessonItem.fromJson(Map<String, dynamic> json) => LessonItem(
        id: json['id'] as String? ?? '',
        number: (json['number'] as num?)?.toInt() ?? 1,
        startTime: json['startTime'] as String? ?? '08:30',
        endTime: json['endTime'] as String? ?? '09:15',
        subject: json['subject'] as String? ?? '',
        room: json['room'] as String? ?? '',
        homework: json['homework'] as String? ?? '',
        done: json['done'] as bool? ?? false,
      );
}

typedef WeeklySchedule = Map<WeekdayKey, List<LessonItem>>;

class BellSlot {
  final int number;
  final String startTime;
  final String endTime;

  const BellSlot({
    required this.number,
    required this.startTime,
    required this.endTime,
  });

  BellSlot copyWith({int? number, String? startTime, String? endTime}) =>
      BellSlot(
        number: number ?? this.number,
        startTime: startTime ?? this.startTime,
        endTime: endTime ?? this.endTime,
      );

  Map<String, dynamic> toJson() => {
        'number': number,
        'startTime': startTime,
        'endTime': endTime,
      };

  factory BellSlot.fromJson(Map<String, dynamic> json) => BellSlot(
        number: (json['number'] as num?)?.toInt() ?? 1,
        startTime: json['startTime'] as String? ?? '08:30',
        endTime: json['endTime'] as String? ?? '09:15',
      );
}

class FormulaItem {
  final String id;
  final FormulaSubject subject;
  final String topic;
  final String name;
  final String expression;
  final String plain;
  final String description;
  final String keywords;
  final String? conditions;
  final String? example;
  final String? legend;
  final String? tip;

  const FormulaItem({
    required this.id,
    required this.subject,
    required this.topic,
    required this.name,
    required this.expression,
    required this.plain,
    required this.description,
    required this.keywords,
    this.conditions,
    this.example,
    this.legend,
    this.tip,
  });
}

class ReferenceTableData {
  final String id;
  final String title;
  final String subtitle;
  final List<String> headers;
  final List<List<String>> rows;

  const ReferenceTableData({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.headers,
    required this.rows,
  });
}
