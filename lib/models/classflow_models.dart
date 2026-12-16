import 'dart:convert';

enum TabId { home, chat, schedule, games, tools, settings }

enum WeekdayKey { mon, tue, wed, thu, fri, sat }

enum ThemeModeOption { dark, amoled, light }

enum FontChoice { sans, mono, rounded }

enum TextSizeOption { small, normal, large }

enum RadiusStyle { sharp, medium, round }

enum BossContentType { history, physics, english, custom }

enum CardDensity { compact, normal, spacious }

enum ClockFormat { h24, h12 }

enum SettingsSectionId { appearance, home, bells, ai, boss, profile }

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

class HomeBlocksConfig {
  final bool clock;
  final bool countdown;
  final bool lessons;
  final bool homework;

  const HomeBlocksConfig({
    this.clock = true,
    this.countdown = true,
    this.lessons = true,
    this.homework = true,
  });

  HomeBlocksConfig copyWith({
    bool? clock,
    bool? countdown,
    bool? lessons,
    bool? homework,
  }) {
    return HomeBlocksConfig(
      clock: clock ?? this.clock,
      countdown: countdown ?? this.countdown,
      lessons: lessons ?? this.lessons,
      homework: homework ?? this.homework,
    );
  }

  Map<String, dynamic> toJson() => {
        'clock': clock,
        'countdown': countdown,
        'lessons': lessons,
        'homework': homework,
      };

  factory HomeBlocksConfig.fromJson(Map<String, dynamic>? json) {
    if (json == null) return const HomeBlocksConfig();
    return HomeBlocksConfig(
      clock: json['clock'] as bool? ?? true,
      countdown: json['countdown'] as bool? ?? true,
      lessons: json['lessons'] as bool? ?? true,
      homework: json['homework'] as bool? ?? true,
    );
  }
}

class AppSettings {
  final CardDensity cardDensity;
  final ThemeModeOption theme;
  final String accentColor;
  final FontChoice fontChoice;
  final TextSizeOption textSize;
  final RadiusStyle radiusStyle;
  final bool animationsEnabled;
  final bool highContrast;

  final HomeBlocksConfig homeBlocks;
  final bool showClockSeconds;
  final ClockFormat clockFormat;

  final String geminiApiKey;
  final String aiModel;
  final String aiSystemPrompt;
  final double aiTemperature;
  final String aiAddressStyle; // 'ty' | 'vy'
  final String aiResponseLength; // 'short' | 'medium' | 'long'

  final String bellStartTime;
  final int lessonDurationMin;
  final int breakDurationMin;
  final int longBreakDurationMin;
  final int longBreakAfterLesson;
  final int lessonsPerDay;
  final int notifyBeforeBellMin;
  final double soundVolume;

  final BossContentType bossContent;
  final String bossCustomTitle;
  final String bossCustomText;

  final String appTitle;
  final String nickname;

  const AppSettings({
    this.cardDensity = CardDensity.normal,
    this.theme = ThemeModeOption.dark,
    this.accentColor = '#DA6EFF',
    this.fontChoice = FontChoice.sans,
    this.textSize = TextSizeOption.normal,
    this.radiusStyle = RadiusStyle.medium,
    this.animationsEnabled = true,
    this.highContrast = false,
    this.homeBlocks = const HomeBlocksConfig(),
    this.showClockSeconds = true,
    this.clockFormat = ClockFormat.h24,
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
    this.notifyBeforeBellMin = 0,
    this.soundVolume = 0.7,
    this.bossContent = BossContentType.history,
    this.bossCustomTitle = 'Конспект лекции по предмету',
    this.bossCustomText =
        'Основные тезисы и определения для подготовки к контрольной работе.\n\n1. Базовые понятия и терминология рассматриваемой темы формируют основу для дальнейшего анализа.\n2. При решении практических заданий необходимо последовательно проверять исходные данные и единицы измерения.',
    this.appTitle = 'ClassFlow',
    this.nickname = '',
  });

  AppSettings copyWith({
    CardDensity? cardDensity,
    ThemeModeOption? theme,
    String? accentColor,
    FontChoice? fontChoice,
    TextSizeOption? textSize,
    RadiusStyle? radiusStyle,
    bool? animationsEnabled,
    bool? highContrast,
    HomeBlocksConfig? homeBlocks,
    bool? showClockSeconds,
    ClockFormat? clockFormat,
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
    int? notifyBeforeBellMin,
    double? soundVolume,
    BossContentType? bossContent,
    String? bossCustomTitle,
    String? bossCustomText,
    String? appTitle,
    String? nickname,
  }) {
    return AppSettings(
      cardDensity: cardDensity ?? this.cardDensity,
      theme: theme ?? this.theme,
      accentColor: accentColor ?? this.accentColor,
      fontChoice: fontChoice ?? this.fontChoice,
      textSize: textSize ?? this.textSize,
      radiusStyle: radiusStyle ?? this.radiusStyle,
      animationsEnabled: animationsEnabled ?? this.animationsEnabled,
      highContrast: highContrast ?? this.highContrast,
      homeBlocks: homeBlocks ?? this.homeBlocks,
      showClockSeconds: showClockSeconds ?? this.showClockSeconds,
      clockFormat: clockFormat ?? this.clockFormat,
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
      notifyBeforeBellMin: notifyBeforeBellMin ?? this.notifyBeforeBellMin,
      soundVolume: soundVolume ?? this.soundVolume,
      bossContent: bossContent ?? this.bossContent,
      bossCustomTitle: bossCustomTitle ?? this.bossCustomTitle,
      bossCustomText: bossCustomText ?? this.bossCustomText,
      appTitle: appTitle ?? this.appTitle,
      nickname: nickname ?? this.nickname,
    );
  }

  Map<String, dynamic> toJson() => {
        'cardDensity': cardDensity.name,
        'theme': theme.name,
        'accentColor': accentColor,
        'fontChoice': fontChoice.name,
        'textSize': textSize.name,
        'radiusStyle': radiusStyle.name,
        'animationsEnabled': animationsEnabled,
        'highContrast': highContrast,
        'homeBlocks': homeBlocks.toJson(),
        'showClockSeconds': showClockSeconds,
        'clockFormat': clockFormat.name,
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
        'notifyBeforeBellMin': notifyBeforeBellMin,
        'soundVolume': soundVolume,
        'bossContent': bossContent.name,
        'bossCustomTitle': bossCustomTitle,
        'bossCustomText': bossCustomText,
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

    return AppSettings(
      cardDensity: parseEnum(CardDensity.values, json['cardDensity'] as String?, defaults.cardDensity),
      theme: parseEnum(ThemeModeOption.values, json['theme'] as String?, defaults.theme),
      accentColor: (json['accentColor'] as String?) ?? defaults.accentColor,
      fontChoice: parseEnum(FontChoice.values, json['fontChoice'] as String?, defaults.fontChoice),
      textSize: parseEnum(TextSizeOption.values, json['textSize'] as String?, defaults.textSize),
      radiusStyle: parseEnum(RadiusStyle.values, json['radiusStyle'] as String?, defaults.radiusStyle),
      animationsEnabled: json['animationsEnabled'] as bool? ?? defaults.animationsEnabled,
      highContrast: json['highContrast'] as bool? ?? defaults.highContrast,
      homeBlocks: HomeBlocksConfig.fromJson(json['homeBlocks'] as Map<String, dynamic>?),
      showClockSeconds: json['showClockSeconds'] as bool? ?? defaults.showClockSeconds,
      clockFormat: parseEnum(ClockFormat.values, json['clockFormat'] as String?, defaults.clockFormat),
      geminiApiKey: (json['geminiApiKey'] as String?) ?? defaults.geminiApiKey,
      aiModel: (json['aiModel'] as String?) ?? defaults.aiModel,
      aiSystemPrompt: (json['aiSystemPrompt'] as String?) ?? defaults.aiSystemPrompt,
      aiTemperature: (json['aiTemperature'] as num?)?.toDouble() ?? defaults.aiTemperature,
      aiAddressStyle: (json['aiAddressStyle'] as String?) ?? defaults.aiAddressStyle,
      aiResponseLength: (json['aiResponseLength'] as String?) ?? defaults.aiResponseLength,
      bellStartTime: (json['bellStartTime'] as String?) ?? defaults.bellStartTime,
      lessonDurationMin: (json['lessonDurationMin'] as num?)?.toInt() ?? defaults.lessonDurationMin,
      breakDurationMin: (json['breakDurationMin'] as num?)?.toInt() ?? defaults.breakDurationMin,
      longBreakDurationMin: (json['longBreakDurationMin'] as num?)?.toInt() ?? defaults.longBreakDurationMin,
      longBreakAfterLesson: (json['longBreakAfterLesson'] as num?)?.toInt() ?? defaults.longBreakAfterLesson,
      lessonsPerDay: (json['lessonsPerDay'] as num?)?.toInt() ?? defaults.lessonsPerDay,
      notifyBeforeBellMin: ((json['notifyBeforeBellMin'] as num?)?.toInt() ?? defaults.notifyBeforeBellMin).clamp(0, 15),
      soundVolume: ((json['soundVolume'] as num?)?.toDouble() ?? defaults.soundVolume).clamp(0.0, 1.0),
      bossContent: parseEnum(BossContentType.values, json['bossContent'] as String?, defaults.bossContent),
      bossCustomTitle: (json['bossCustomTitle'] as String?) ?? defaults.bossCustomTitle,
      bossCustomText: (json['bossCustomText'] as String?) ?? defaults.bossCustomText,
      appTitle: (json['appTitle'] as String?) ?? defaults.appTitle,
      nickname: (json['nickname'] as String?) ?? defaults.nickname,
    );
  }

  String toRawJson() => jsonEncode(toJson());
}

class ChatImageAttachment {
  final String mimeType;
  final String data; // base64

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
