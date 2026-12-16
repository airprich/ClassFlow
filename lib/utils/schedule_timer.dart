import '../models/classflow_models.dart';

/// Returns WeekdayKey or null if Sunday.
WeekdayKey? getTodayWeekdayKey([DateTime? date]) {
  final d = date ?? DateTime.now();
  switch (d.weekday) {
    case DateTime.monday:
      return WeekdayKey.mon;
    case DateTime.tuesday:
      return WeekdayKey.tue;
    case DateTime.wednesday:
      return WeekdayKey.wed;
    case DateTime.thursday:
      return WeekdayKey.thu;
    case DateTime.friday:
      return WeekdayKey.fri;
    case DateTime.saturday:
      return WeekdayKey.sat;
    default:
      return null; // Sunday
  }
}

int parseTimeToSeconds(String hhmm) {
  final parts = hhmm.split(':');
  if (parts.length < 2) return 0;
  final h = int.tryParse(parts[0]);
  final m = int.tryParse(parts[1]);
  if (h == null || m == null) return 0;
  return h * 3600 + m * 60;
}

String formatMMSS(int totalSeconds) {
  final clamped = totalSeconds < 0 ? 0 : totalSeconds;
  final hrs = clamped ~/ 3600;
  final mins = (clamped % 3600) ~/ 60;
  final secs = clamped % 60;
  if (hrs > 0) {
    return '${hrs.toString().padLeft(2, '0')}:${mins.toString().padLeft(2, '0')}:${secs.toString().padLeft(2, '0')}';
  }
  return '${mins.toString().padLeft(2, '0')}:${secs.toString().padLeft(2, '0')}';
}

String pluralMinutesAccusative(double minutes) {
  final m = minutes <= 0 ? 0 : minutes.ceil();
  final mod100 = m % 100;
  final mod10 = m % 10;
  if (mod100 >= 11 && mod100 <= 14) return '$m минут';
  if (mod10 == 1) return '$m минуту';
  if (mod10 >= 2 && mod10 <= 4) return '$m минуты';
  return '$m минут';
}

enum ScheduleKind { lesson, breakTime, before, after, weekend }

class LiveScheduleStatus {
  final ScheduleKind kind;
  final String kicker;
  final String headline;
  final String ringLabel;
  final String statusLine;
  final String detailLine;
  final int remainingSeconds;
  final int progress; // 0..100
  final String leftStatLabel;
  final String leftStatValue;
  final String rightStatLabel;
  final String rightStatValue;
  final LessonItem? currentLesson;
  final LessonItem? nextLesson;
  final List<LessonItem> todayLessons;

  const LiveScheduleStatus({
    required this.kind,
    required this.kicker,
    required this.headline,
    required this.ringLabel,
    required this.statusLine,
    required this.detailLine,
    required this.remainingSeconds,
    required this.progress,
    required this.leftStatLabel,
    required this.leftStatValue,
    required this.rightStatLabel,
    required this.rightStatValue,
    required this.currentLesson,
    required this.nextLesson,
    required this.todayLessons,
  });
}

LiveScheduleStatus computeLiveScheduleStatus(
  DateTime now,
  WeeklySchedule schedule,
  List<BellSlot> bells,
) {
  final todayKey = getTodayWeekdayKey(now);

  if (todayKey == null) {
    final monList = List<LessonItem>.from(schedule[WeekdayKey.mon] ?? []);
    monList.sort((a, b) {
      final cmp = parseTimeToSeconds(a.startTime).compareTo(parseTimeToSeconds(b.startTime));
      return cmp != 0 ? cmp : a.number.compareTo(b.number);
    });
    return LiveScheduleStatus(
      kind: ScheduleKind.weekend,
      kicker: 'Воскресенье',
      headline: 'Выходной',
      ringLabel: 'отдых перед неделей',
      statusLine: 'Сегодня уроков нет',
      detailLine: monList.isNotEmpty
          ? 'В понедельник 1 урок в ${monList.first.startTime} (${monList.first.subject})'
          : 'Расписание на понедельник пока пусто',
      remainingSeconds: 0,
      progress: 100,
      leftStatLabel: 'Первый урок Пн',
      leftStatValue: monList.isNotEmpty ? monList.first.startTime : '—',
      rightStatLabel: 'Уроков в Пн',
      rightStatValue: '${monList.length}',
      currentLesson: null,
      nextLesson: monList.isNotEmpty ? monList.first : null,
      todayLessons: const [],
    );
  }

  final rawLessons = schedule[todayKey] ?? [];
  final List<LessonItem> todayLessons;
  if (rawLessons.isNotEmpty) {
    todayLessons = List<LessonItem>.from(rawLessons)
      ..sort((a, b) {
        final cmp = parseTimeToSeconds(a.startTime).compareTo(parseTimeToSeconds(b.startTime));
        return cmp != 0 ? cmp : a.number.compareTo(b.number);
      });
  } else {
    final sortedBells = List<BellSlot>.from(bells)..sort((a, b) => a.number.compareTo(b.number));
    todayLessons = sortedBells
        .map((b) => LessonItem(
              id: 'bell-${b.number}',
              number: b.number,
              startTime: b.startTime,
              endTime: b.endTime,
              subject: '${b.number} урок',
            ))
        .toList();
  }

  if (todayLessons.isEmpty) {
    return const LiveScheduleStatus(
      kind: ScheduleKind.after,
      kicker: 'Расписание',
      headline: 'Нет уроков',
      ringLabel: 'свободный день',
      statusLine: 'На сегодня уроки не заданы',
      detailLine: 'Добавьте предметы во вкладке «Расписание»',
      remainingSeconds: 0,
      progress: 0,
      leftStatLabel: 'Начало',
      leftStatValue: '—',
      rightStatLabel: 'Конец',
      rightStatValue: '—',
      currentLesson: null,
      nextLesson: null,
      todayLessons: [],
    );
  }

  final nowSec = now.hour * 3600 + now.minute * 60 + now.second;
  final firstLesson = todayLessons.first;
  final lastLesson = todayLessons.last;
  final firstStartSec = parseTimeToSeconds(firstLesson.startTime);
  final lastEndSec = parseTimeToSeconds(lastLesson.endTime);

  if (nowSec < firstStartSec) {
    final remSec = firstStartSec - nowSec;
    final remMin = (remSec / 60).ceilToDouble();
    const windowSec = 3600;
    final progress = remSec <= windowSec
        ? (((windowSec - remSec) / windowSec) * 100).round().clamp(0, 99)
        : 0;
    return LiveScheduleStatus(
      kind: ScheduleKind.before,
      kicker: 'Скоро урок ${firstLesson.number}${firstLesson.room.isNotEmpty ? ' · ${firstLesson.room}' : ''}',
      headline: firstLesson.subject,
      ringLabel: 'до начала урока',
      statusLine: 'Первый урок — ${firstLesson.subject}',
      detailLine: 'Начало через ${pluralMinutesAccusative(remMin)}',
      remainingSeconds: remSec,
      progress: progress,
      leftStatLabel: 'Начало урока',
      leftStatValue: firstLesson.startTime,
      rightStatLabel: 'Конец уроков',
      rightStatValue: lastLesson.endTime,
      currentLesson: null,
      nextLesson: firstLesson,
      todayLessons: todayLessons,
    );
  }

  if (nowSec >= lastEndSec) {
    return LiveScheduleStatus(
      kind: ScheduleKind.after,
      kicker: 'Всего уроков: ${todayLessons.length}',
      headline: 'Уроки закончились',
      ringLabel: 'на сегодня всё',
      statusLine: 'Все занятия на сегодня завершены',
      detailLine: 'Последний звонок прозвенел в ${lastLesson.endTime}',
      remainingSeconds: 0,
      progress: 100,
      leftStatLabel: 'Первый урок',
      leftStatValue: firstLesson.startTime,
      rightStatLabel: 'Конец уроков',
      rightStatValue: lastLesson.endTime,
      currentLesson: null,
      nextLesson: null,
      todayLessons: todayLessons,
    );
  }

  for (var i = 0; i < todayLessons.length; i++) {
    final lesson = todayLessons[i];
    final startSec = parseTimeToSeconds(lesson.startTime);
    final endSec = parseTimeToSeconds(lesson.endTime);

    if (nowSec >= startSec && nowSec < endSec) {
      final total = (endSec - startSec) <= 0 ? 1 : (endSec - startSec);
      final elapsed = nowSec - startSec;
      final remSec = endSec - nowSec;
      final remMin = (remSec / 60).ceilToDouble();
      final nextLesson = i + 1 < todayLessons.length ? todayLessons[i + 1] : null;
      return LiveScheduleStatus(
        kind: ScheduleKind.lesson,
        kicker: 'Урок ${lesson.number}${lesson.room.isNotEmpty ? ' · ${lesson.room}' : ''}',
        headline: lesson.subject,
        ringLabel: nextLesson != null ? 'до перемены' : 'до конца урока',
        statusLine: 'Сейчас идёт: ${lesson.subject}',
        detailLine: nextLesson != null
            ? 'До перемены ${pluralMinutesAccusative(remMin)} · Далее ${nextLesson.subject}'
            : 'Последний урок · до конца ${pluralMinutesAccusative(remMin)}',
        remainingSeconds: remSec,
        progress: ((elapsed / total) * 100).round().clamp(0, 100),
        leftStatLabel: 'Конец урока',
        leftStatValue: lesson.endTime,
        rightStatLabel: 'Конец уроков',
        rightStatValue: lastLesson.endTime,
        currentLesson: lesson,
        nextLesson: nextLesson,
        todayLessons: todayLessons,
      );
    }

    if (i + 1 < todayLessons.length) {
      final next = todayLessons[i + 1];
      final nextStartSec = parseTimeToSeconds(next.startTime);
      if (nowSec >= endSec && nowSec < nextStartSec) {
        final total = (nextStartSec - endSec) <= 0 ? 1 : (nextStartSec - endSec);
        final elapsed = nowSec - endSec;
        final remSec = nextStartSec - nowSec;
        final remMin = (remSec / 60).ceilToDouble();
        return LiveScheduleStatus(
          kind: ScheduleKind.breakTime,
          kicker: 'Перемена · после ${lesson.number} урока',
          headline: 'Перемена',
          ringLabel: 'до конца перемены',
          statusLine: 'Следующий: ${next.subject}${next.room.isNotEmpty ? ' (${next.room})' : ''}',
          detailLine: 'До начала ${next.number} урока ${pluralMinutesAccusative(remMin)}',
          remainingSeconds: remSec,
          progress: ((elapsed / total) * 100).round().clamp(0, 100),
          leftStatLabel: 'Начало урока',
          leftStatValue: next.startTime,
          rightStatLabel: 'Конец уроков',
          rightStatValue: lastLesson.endTime,
          currentLesson: null,
          nextLesson: next,
          todayLessons: todayLessons,
        );
      }
    }
  }

  return LiveScheduleStatus(
    kind: ScheduleKind.after,
    kicker: 'Расписание',
    headline: 'Уроки закончились',
    ringLabel: 'на сегодня всё',
    statusLine: 'Все занятия завершены',
    detailLine: 'Последний урок закончился в ${lastLesson.endTime}',
    remainingSeconds: 0,
    progress: 100,
    leftStatLabel: 'Начало',
    leftStatValue: firstLesson.startTime,
    rightStatLabel: 'Конец уроков',
    rightStatValue: lastLesson.endTime,
    currentLesson: null,
    nextLesson: null,
    todayLessons: todayLessons,
  );
}

List<BellSlot> generateBellsFromSettings(AppSettings settings) {
  final parts = settings.bellStartTime.split(':');
  final startH = int.tryParse(parts.isNotEmpty ? parts[0] : '8') ?? 8;
  final startM = int.tryParse(parts.length > 1 ? parts[1] : '30') ?? 30;
  var cursorMin = startH * 60 + startM;

  final count = settings.lessonsPerDay.clamp(1, 12);
  final lessonDur = settings.lessonDurationMin.clamp(15, 90);
  final breakDur = settings.breakDurationMin.clamp(5, 60);
  final longBreakDur = settings.longBreakDurationMin.clamp(5, 60);
  final longAfter = settings.longBreakAfterLesson.clamp(1, 12);

  String fmt(int totalMin) {
    final norm = ((totalMin % 1440) + 1440) % 1440;
    final hh = norm ~/ 60;
    final mm = norm % 60;
    return '${hh.toString().padLeft(2, '0')}:${mm.toString().padLeft(2, '0')}';
  }

  final slots = <BellSlot>[];
  for (var i = 1; i <= count; i++) {
    final start = fmt(cursorMin);
    cursorMin += lessonDur;
    final end = fmt(cursorMin);
    slots.add(BellSlot(number: i, startTime: start, endTime: end));
    cursorMin += (i == longAfter ? longBreakDur : breakDur);
  }
  return slots;
}

String formatHHMMDisplay(String hhmm, ClockFormat format) {
  if (!hhmm.contains(':') || format == ClockFormat.h24) return hhmm;
  final parts = hhmm.split(':');
  final h = int.tryParse(parts[0]);
  final m = int.tryParse(parts[1]);
  if (h == null || m == null) return hhmm;
  final period = h >= 12 ? 'PM' : 'AM';
  final h12 = h % 12 == 0 ? 12 : h % 12;
  return '$h12:${m.toString().padLeft(2, '0')} $period';
}
