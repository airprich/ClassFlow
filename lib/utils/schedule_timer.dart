import '../models/classflow_models.dart';
import 'app_l10n.dart';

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

String pluralMinutesAccusative(double minutes, {AppLanguage lang = AppLanguage.ru}) {
  final m = minutes <= 0 ? 0 : minutes.ceil();
  if (lang == AppLanguage.en) {
    return '$m min';
  }
  if (lang == AppLanguage.kk) {
    return '$m минут';
  }
  final mod100 = m % 100;
  final mod10 = m % 10;
  if (lang == AppLanguage.uk) {
    if (mod100 >= 11 && mod100 <= 14) return '$m хвилин';
    if (mod10 == 1) return '$m хвилину';
    if (mod10 >= 2 && mod10 <= 4) return '$m хвилини';
    return '$m хвилин';
  }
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
  List<BellSlot> bells, {
  AppLanguage language = AppLanguage.ru,
}) {
  final l = AppL10n(language);
  final todayKey = getTodayWeekdayKey(now);

  if (todayKey == null) {
    final monList = List<LessonItem>.from(schedule[WeekdayKey.mon] ?? []);
    monList.sort((a, b) {
      final cmp = parseTimeToSeconds(a.startTime).compareTo(parseTimeToSeconds(b.startTime));
      return cmp != 0 ? cmp : a.number.compareTo(b.number);
    });
    return LiveScheduleStatus(
      kind: ScheduleKind.weekend,
      kicker: l.t('Воскресенье', 'Sunday'),
      headline: l.t('Выходной', 'Day off'),
      ringLabel: l.t('отдых перед неделей', 'rest before the week'),
      statusLine: l.t('Сегодня уроков нет', 'No classes today'),
      detailLine: monList.isNotEmpty
          ? l.t(
              'В понедельник 1 урок в ${monList.first.startTime} (${monList.first.subject})',
              'Monday 1st class at ${monList.first.startTime} (${monList.first.subject})',
              kk: 'Дүйсенбіде 1-сабақ ${monList.first.startTime}-да (${monList.first.subject})',
              uk: 'У понеділок 1 урок о ${monList.first.startTime} (${monList.first.subject})')
          : l.t('Расписание на понедельник пока пусто',
              'Monday schedule is empty'),
      remainingSeconds: 0,
      progress: 100,
      leftStatLabel: l.t('Первый урок Пн', 'Mon 1st class'),
      leftStatValue: monList.isNotEmpty ? monList.first.startTime : '—',
      rightStatLabel: l.t('Уроков в Пн', 'Mon classes'),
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
              subject: l.t('${b.number} урок', 'Lesson ${b.number}',
                  kk: '${b.number}-сабақ', uk: '${b.number} урок'),
            ))
        .toList();
  }

  if (todayLessons.isEmpty) {
    return LiveScheduleStatus(
      kind: ScheduleKind.after,
      kicker: l.t('Расписание', 'Schedule'),
      headline: l.t('Нет уроков', 'No classes'),
      ringLabel: l.t('свободный день', 'free day'),
      statusLine: l.t('На сегодня уроки не заданы', 'No classes set for today'),
      detailLine: l.t('Добавьте предметы во вкладке «Расписание»',
          'Add subjects in the Schedule tab'),
      remainingSeconds: 0,
      progress: 0,
      leftStatLabel: l.t('Начало', 'Start'),
      leftStatValue: '—',
      rightStatLabel: l.t('Конец', 'End'),
      rightStatValue: '—',
      currentLesson: null,
      nextLesson: null,
      todayLessons: const [],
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
      kicker: l.t('Скоро урок ${firstLesson.number}', 'Soon: lesson ${firstLesson.number}',
              kk: 'Жақында ${firstLesson.number}-сабақ',
              uk: 'Скоро урок ${firstLesson.number}') +
          (firstLesson.room.isNotEmpty ? ' · ${firstLesson.room}' : ''),
      headline: firstLesson.subject,
      ringLabel: l.t('до начала урока', 'until class starts'),
      statusLine: l.t('Первый урок — ${firstLesson.subject}',
          'First class — ${firstLesson.subject}',
          kk: 'Бірінші сабақ — ${firstLesson.subject}',
          uk: 'Перший урок — ${firstLesson.subject}'),
      detailLine: l.t(
          'Начало через ${pluralMinutesAccusative(remMin, lang: language)}',
          'Starts in ${pluralMinutesAccusative(remMin, lang: language)}',
          kk: '${pluralMinutesAccusative(remMin, lang: language)} кейін басталады',
          uk: 'Початок через ${pluralMinutesAccusative(remMin, lang: language)}'),
      remainingSeconds: remSec,
      progress: progress,
      leftStatLabel: l.t('Начало урока', 'Class starts'),
      leftStatValue: firstLesson.startTime,
      rightStatLabel: l.t('Конец уроков', 'Classes end'),
      rightStatValue: lastLesson.endTime,
      currentLesson: null,
      nextLesson: firstLesson,
      todayLessons: todayLessons,
    );
  }

  if (nowSec >= lastEndSec) {
    return LiveScheduleStatus(
      kind: ScheduleKind.after,
      kicker: l.t('Всего уроков: ${todayLessons.length}',
          'Total classes: ${todayLessons.length}',
          kk: 'Барлық сабақ: ${todayLessons.length}',
          uk: 'Усього уроків: ${todayLessons.length}'),
      headline: l.t('Уроки закончились', 'Classes are over'),
      ringLabel: l.t('на сегодня всё', 'all done for today'),
      statusLine: l.t('Все занятия на сегодня завершены',
          'All classes for today are finished'),
      detailLine: l.t('Последний звонок прозвенел в ${lastLesson.endTime}',
          'Last bell rang at ${lastLesson.endTime}',
          kk: 'Соңғы қоңырау ${lastLesson.endTime}-да соғылды',
          uk: 'Останній дзвінок пролунав о ${lastLesson.endTime}'),
      remainingSeconds: 0,
      progress: 100,
      leftStatLabel: l.t('Первый урок', 'First class'),
      leftStatValue: firstLesson.startTime,
      rightStatLabel: l.t('Конец уроков', 'Classes end'),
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
        kicker: l.t('Урок ${lesson.number}', 'Lesson ${lesson.number}',
                kk: '${lesson.number}-сабақ', uk: 'Урок ${lesson.number}') +
            (lesson.room.isNotEmpty ? ' · ${lesson.room}' : ''),
        headline: lesson.subject,
        ringLabel: nextLesson != null
            ? l.t('до перемены', 'until break')
            : l.t('до конца урока', 'until class ends'),
        statusLine: l.t('Сейчас идёт: ${lesson.subject}',
            'In progress: ${lesson.subject}',
            kk: 'Қазір өтіп жатыр: ${lesson.subject}',
            uk: 'Зараз триває: ${lesson.subject}'),
        detailLine: nextLesson != null
            ? l.t(
                'До перемены ${pluralMinutesAccusative(remMin, lang: language)} · Далее ${nextLesson.subject}',
                'Break in ${pluralMinutesAccusative(remMin, lang: language)} · Next: ${nextLesson.subject}',
                kk: 'Үзіліске дейін ${pluralMinutesAccusative(remMin, lang: language)} · Келесі ${nextLesson.subject}',
                uk: 'До перерви ${pluralMinutesAccusative(remMin, lang: language)} · Далі ${nextLesson.subject}')
            : l.t(
                'Последний урок · до конца ${pluralMinutesAccusative(remMin, lang: language)}',
                'Last class · ${pluralMinutesAccusative(remMin, lang: language)} left',
                kk: 'Соңғы сабақ · соңына дейін ${pluralMinutesAccusative(remMin, lang: language)}',
                uk: 'Останній урок · до кінця ${pluralMinutesAccusative(remMin, lang: language)}'),
        remainingSeconds: remSec,
        progress: ((elapsed / total) * 100).round().clamp(0, 100),
        leftStatLabel: l.t('Конец урока', 'Class ends'),
        leftStatValue: lesson.endTime,
        rightStatLabel: l.t('Конец уроков', 'Classes end'),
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
          kicker: l.t('Перемена · после ${lesson.number} урока',
              'Break · after lesson ${lesson.number}',
              kk: 'Үзіліс · ${lesson.number}-сабақтан кейін',
              uk: 'Перерва · після ${lesson.number} уроку'),
          headline: l.t('Перемена', 'Break'),
          ringLabel: l.t('до конца перемены', 'until break ends'),
          statusLine: '${l.t('Следующий: ', 'Next: ')}${next.subject}${next.room.isNotEmpty ? ' (${next.room})' : ''}',
          detailLine: l.t(
              'До начала ${next.number} урока ${pluralMinutesAccusative(remMin, lang: language)}',
              'Lesson ${next.number} starts in ${pluralMinutesAccusative(remMin, lang: language)}',
              kk: '${next.number}-сабақ басталғанға дейін ${pluralMinutesAccusative(remMin, lang: language)}',
              uk: 'До початку ${next.number} уроку ${pluralMinutesAccusative(remMin, lang: language)}'),
          remainingSeconds: remSec,
          progress: ((elapsed / total) * 100).round().clamp(0, 100),
          leftStatLabel: l.t('Начало урока', 'Next starts'),
          leftStatValue: next.startTime,
          rightStatLabel: l.t('Конец уроков', 'Classes end'),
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
    kicker: l.t('Расписание', 'Schedule'),
    headline: l.t('Уроки закончились', 'Classes are over'),
    ringLabel: l.t('на сегодня всё', 'all done for today'),
    statusLine: l.t('Все занятия завершены', 'All classes finished'),
    detailLine: l.t('Последний урок закончился в ${lastLesson.endTime}',
        'Last class ended at ${lastLesson.endTime}',
        kk: 'Соңғы сабақ ${lastLesson.endTime}-да аяқталды',
        uk: 'Останній урок закінчився о ${lastLesson.endTime}'),
    remainingSeconds: 0,
    progress: 100,
    leftStatLabel: l.t('Начало', 'Start'),
    leftStatValue: firstLesson.startTime,
    rightStatLabel: l.t('Конец уроков', 'Classes end'),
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
