import '../models/classflow_models.dart';

class OcrTextLine {
  final String text;
  final int x;
  final int y;
  final int w;
  final int h;

  const OcrTextLine({
    required this.text,
    required this.x,
    required this.y,
    required this.w,
    required this.h,
  });

  factory OcrTextLine.fromMap(Map<dynamic, dynamic> m) => OcrTextLine(
        text: (m['text'] ?? '').toString().trim(),
        x: (m['x'] as num?)?.toInt() ?? 0,
        y: (m['y'] as num?)?.toInt() ?? 0,
        w: (m['w'] as num?)?.toInt() ?? 0,
        h: (m['h'] as num?)?.toInt() ?? 0,
      );
}

class ScheduleOcrResult {
  final Map<WeekdayKey, List<LessonItem>> byDay;
  final String rawText;
  final int totalCount;

  const ScheduleOcrResult({
    required this.byDay,
    required this.rawText,
    required this.totalCount,
  });
}

class ScheduleOcrParser {
  static final _dayPatterns = <(WeekdayKey, RegExp)>[
    (
      WeekdayKey.mon,
      RegExp(r'(?:^|\b)(понедельник|пон\.?|пн\.?|monday|mon\.?)(?:\b|$)',
          caseSensitive: false, unicode: true)
    ),
    (
      WeekdayKey.tue,
      RegExp(r'(?:^|\b)(вторник|вт\.?|tuesday|tue\.?)(?:\b|$)',
          caseSensitive: false, unicode: true)
    ),
    (
      WeekdayKey.wed,
      RegExp(r'(?:^|\b)(среда|ср\.?|wednesday|wed\.?)(?:\b|$)',
          caseSensitive: false, unicode: true)
    ),
    (
      WeekdayKey.thu,
      RegExp(r'(?:^|\b)(четверг|чет\.?|чт\.?|thursday|thu\.?)(?:\b|$)',
          caseSensitive: false, unicode: true)
    ),
    (
      WeekdayKey.fri,
      RegExp(r'(?:^|\b)(пятница|пят\.?|пт\.?|friday|fri\.?)(?:\b|$)',
          caseSensitive: false, unicode: true)
    ),
    (
      WeekdayKey.sat,
      RegExp(r'(?:^|\b)(суббота|суб\.?|сб\.?|saturday|sat\.?)(?:\b|$)',
          caseSensitive: false, unicode: true)
    ),
  ];

  static final _timeRangeRe = RegExp(
    r'(\d{1,2})[:.](\d{2})\s*[-–—~]\s*(\d{1,2})[:.](\d{2})',
  );
  static final _singleTimeRe = RegExp(r'(?<!\d)(\d{1,2})[:.](\d{2})(?!\d)');
  static final _leadingNumRe = RegExp(r'^\s*(?:№\s*)?(\d{1,2})\s*[.)\-:|]?\s+');
  static final _roomExplicitRe = RegExp(
    r'(?:каб\.?|кабинет|к\.|ауд\.?|ауд|rm\.?|room)\s*[:.]?\s*([0-9]{1,4}[а-яa-z]?|спортзал|актовый(?:\s+зал)?|gym)\b',
    caseSensitive: false,
    unicode: true,
  );
  static final _roomTrailingWordRe = RegExp(
    r'\b(спортзал|актовый\s+зал|библиотека|gym)\s*$',
    caseSensitive: false,
    unicode: true,
  );
  static final _roomTrailingNumRe = RegExp(r'\s+([0-9]{2,4}[а-яa-z]?)\s*$',
      caseSensitive: false, unicode: true);

  static final _noiseHeaderRe = RegExp(
    r'^(?:расписание(?:\s+уроков)?|звонки|предметы?|кабинет|время|урок|класс|schedule|timetable|subject|room|time|class)\s*$',
    caseSensitive: false,
    unicode: true,
  );

  static ScheduleOcrResult parse({
    required String rawText,
    required List<OcrTextLine> lines,
    required int imgW,
    required WeekdayKey fallbackDay,
    required List<BellSlot> bells,
    required int lessonDurationMin,
  }) {
    final orderedStrings = _buildLogicalLines(rawText, lines, imgW);
    final result = <WeekdayKey, List<LessonItem>>{};
    var currentDay = fallbackDay;
    var counter = 0;

    for (var rawLine in orderedStrings) {
      var line = _cleanSpaces(rawLine);
      if (line.length < 2) continue;

      // Check if line contains or starts with a weekday header
      final matchedDay = _detectDayHeader(line);
      if (matchedDay != null) {
        currentDay = matchedDay.$1;
        final remainder = _cleanSpaces(matchedDay.$2);
        if (remainder.length < 2) {
          continue;
        }
        line = remainder;
      }

      if (_noiseHeaderRe.hasMatch(line)) continue;

      // Extract time range or single start time
      String? startTime;
      String? endTime;
      final rangeMatch = _timeRangeRe.firstMatch(line);
      if (rangeMatch != null) {
        startTime = _fmtTime(rangeMatch.group(1)!, rangeMatch.group(2)!);
        endTime = _fmtTime(rangeMatch.group(3)!, rangeMatch.group(4)!);
        line = _cleanSpaces(line.replaceRange(rangeMatch.start, rangeMatch.end, ' '));
      } else {
        final singleMatch = _singleTimeRe.firstMatch(line);
        if (singleMatch != null) {
          final h = int.tryParse(singleMatch.group(1)!) ?? -1;
          final m = int.tryParse(singleMatch.group(2)!) ?? -1;
          if (h >= 7 && h <= 22 && m >= 0 && m < 60) {
            startTime = _fmtTime(singleMatch.group(1)!, singleMatch.group(2)!);
            endTime = _addMinutes(startTime, lessonDurationMin);
            line = _cleanSpaces(
                line.replaceRange(singleMatch.start, singleMatch.end, ' '));
          }
        }
      }

      // Extract lesson number
      int? lessonNum;
      final numMatch = _leadingNumRe.firstMatch(line);
      if (numMatch != null) {
        final n = int.tryParse(numMatch.group(1)!) ?? 0;
        if (n >= 1 && n <= 12) {
          lessonNum = n;
          line = _cleanSpaces(line.substring(numMatch.end));
        }
      }

      // Extract room
      var room = '';
      final expRoom = _roomExplicitRe.firstMatch(line);
      if (expRoom != null) {
        room = (expRoom.group(1) ?? '').trim();
        line = _cleanSpaces(line.replaceRange(expRoom.start, expRoom.end, ' '));
      } else {
        final wordRoom = _roomTrailingWordRe.firstMatch(line);
        if (wordRoom != null) {
          room = (wordRoom.group(1) ?? '').trim();
          line = _cleanSpaces(line.substring(0, wordRoom.start));
        } else {
          final numRoom = _roomTrailingNumRe.firstMatch(line);
          if (numRoom != null) {
            final candidate = (numRoom.group(1) ?? '').trim();
            final without = _cleanSpaces(line.substring(0, numRoom.start));
            if (_hasLetters(without)) {
              room = candidate;
              line = without;
            }
          }
        }
      }

      // Clean subject
      var subject = line
          .replaceAll(RegExp(r'^[\s\-–—.,:;|/\\]+'), '')
          .replaceAll(RegExp(r'[\s\-–—.,:;|/\\]+$'), '')
          .trim();

      if (!_hasLetters(subject) || subject.length < 2) continue;
      if (_noiseHeaderRe.hasMatch(subject)) continue;

      final dayList = result.putIfAbsent(currentDay, () => []);
      final num = lessonNum ?? (dayList.length + 1);
      final bell = bells.where((b) => b.number == num).firstOrNull;
      final finalStart = startTime ?? bell?.startTime ?? '08:30';
      final finalEnd =
          endTime ?? bell?.endTime ?? _addMinutes(finalStart, lessonDurationMin);

      counter++;
      dayList.add(
        LessonItem(
          id: 'ocr-${currentDay.name}-$counter-${DateTime.now().millisecondsSinceEpoch}',
          number: num,
          startTime: finalStart,
          endTime: finalEnd,
          subject: _capitalizeFirst(subject),
          room: room,
        ),
      );
    }

    for (final list in result.values) {
      list.sort((a, b) => a.number.compareTo(b.number));
    }

    final totalCount =
        result.values.fold<int>(0, (sum, list) => sum + list.length);
    return ScheduleOcrResult(
      byDay: result,
      rawText: rawText,
      totalCount: totalCount,
    );
  }

  static List<String> _buildLogicalLines(
      String rawText, List<OcrTextLine> lines, int imgW) {
    final valid = lines.where((l) => l.text.isNotEmpty).toList();
    if (valid.isEmpty) {
      return rawText
          .split(RegExp(r'\r?\n'))
          .map((e) => e.trim())
          .where((e) => e.isNotEmpty)
          .toList();
    }

    // Check if there are weekday headers in both left and right halves (2-column layout)
    if (imgW > 200) {
      var hasLeftDay = false;
      var hasRightDay = false;
      for (final l in valid) {
        if (_detectDayHeader(l.text) != null) {
          if (l.x + l.w / 2 < imgW * 0.46) {
            hasLeftDay = true;
          } else if (l.x > imgW * 0.48) {
            hasRightDay = true;
          }
        }
      }
      if (hasLeftDay && hasRightDay) {
        final mid = imgW * 0.48;
        final left = valid.where((l) => (l.x + l.w / 2) < mid).toList();
        final right = valid.where((l) => (l.x + l.w / 2) >= mid).toList();
        return [..._mergeHorizontalRows(left), ..._mergeHorizontalRows(right)];
      }
    }

    return _mergeHorizontalRows(valid);
  }

  static List<String> _mergeHorizontalRows(List<OcrTextLine> items) {
    if (items.isEmpty) return const [];
    final sorted = List<OcrTextLine>.from(items)
      ..sort((a, b) => a.y.compareTo(b.y));

    final rows = <List<OcrTextLine>>[];
    for (final item in sorted) {
      if (rows.isEmpty) {
        rows.add([item]);
        continue;
      }
      final lastRow = rows.last;
      final avgY = lastRow.map((e) => e.y).reduce((a, b) => a + b) / lastRow.length;
      final avgH = lastRow.map((e) => e.h).reduce((a, b) => a + b) / lastRow.length;
      final threshold = (avgH * 0.6).clamp(12.0, 40.0);
      if ((item.y - avgY).abs() <= threshold) {
        lastRow.add(item);
      } else {
        rows.add([item]);
      }
    }

    return rows.map((row) {
      row.sort((a, b) => a.x.compareTo(b.x));
      return row.map((e) => e.text).join(' ').trim();
    }).toList();
  }

  static (WeekdayKey, String)? _detectDayHeader(String line) {
    for (final (day, re) in _dayPatterns) {
      final m = re.firstMatch(line);
      if (m != null && m.start <= 4) {
        final rest = line.replaceRange(m.start, m.end, ' ');
        return (day, rest);
      }
    }
    return null;
  }

  static String _fmtTime(String hRaw, String mRaw) {
    final h = (int.tryParse(hRaw) ?? 0).clamp(0, 23);
    final m = (int.tryParse(mRaw) ?? 0).clamp(0, 59);
    return '${h.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}';
  }

  static String _addMinutes(String hhmm, int delta) {
    final parts = hhmm.split(':');
    final h = int.tryParse(parts[0]) ?? 8;
    final m = int.tryParse(parts.length > 1 ? parts[1] : '30') ?? 30;
    final total = (h * 60 + m + delta) % 1440;
    return '${(total ~/ 60).toString().padLeft(2, '0')}:${(total % 60).toString().padLeft(2, '0')}';
  }

  static bool _hasLetters(String s) =>
      RegExp(r'[а-яёa-z]', caseSensitive: false, unicode: true).hasMatch(s);

  static String _cleanSpaces(String s) =>
      s.replaceAll(RegExp(r'[|_]+'), ' ').replaceAll(RegExp(r'\s+'), ' ').trim();

  static String _capitalizeFirst(String s) {
    if (s.isEmpty) return s;
    return s[0].toUpperCase() + s.substring(1);
  }
}
