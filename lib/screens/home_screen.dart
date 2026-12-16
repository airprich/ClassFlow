import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../models/classflow_models.dart';
import '../utils/schedule_timer.dart';
import '../utils/theme_helper.dart';

class HomeScreen extends StatelessWidget {
  final AppSettings settings;
  final DateTime now;
  final WeeklySchedule schedule;
  final List<BellSlot> bells;
  final ValueChanged<TabId> onNavigateTab;
  final void Function(WeekdayKey day, String lessonId) onToggleHomework;

  const HomeScreen({
    super.key,
    required this.settings,
    required this.now,
    required this.schedule,
    required this.bells,
    required this.onNavigateTab,
    required this.onToggleHomework,
  });

  String _formatDateRu(DateTime d) {
    const weekdays = [
      'Понедельник',
      'Вторник',
      'Среда',
      'Четверг',
      'Пятница',
      'Суббота',
      'Воскресенье',
    ];
    const months = [
      'января',
      'февраля',
      'марта',
      'апреля',
      'мая',
      'июня',
      'июля',
      'августа',
      'сентября',
      'октября',
      'ноября',
      'декабря',
    ];
    return '${weekdays[d.weekday - 1]}, ${d.day} ${months[d.month - 1]}';
  }

  @override
  Widget build(BuildContext context) {
    final p = ClassFlowPalette.fromSettings(settings);
    final pad = cardPaddingFromSettings(settings);
    final radius = cardRadiusFromSettings(settings);
    final live = computeLiveScheduleStatus(now, schedule, bells);
    final todayKey = getTodayWeekdayKey(now);
    final hwTargetDay = todayKey ?? WeekdayKey.mon;

    final hwLessons = List<LessonItem>.from(schedule[hwTargetDay] ?? [])
      ..retainWhere((l) => l.homework.trim().isNotEmpty)
      ..sort((a, b) => a.number.compareTo(b.number));
    final hwDoneCount = hwLessons.where((l) => l.done).length;

    final blocks = settings.homeBlocks;
    if (!blocks.clock && !blocks.countdown && !blocks.lessons && !blocks.homework) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Card(
            child: Padding(
              padding: EdgeInsets.all(pad),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Все блоки на главной скрыты',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w600,
                      color: p.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Включите нужные виджеты в разделе «Главная и часы» в настройках.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 13, color: p.textSecondary),
                  ),
                  const SizedBox(height: 16),
                  FilledButton.icon(
                    onPressed: () => onNavigateTab(TabId.settings),
                    icon: const Icon(Icons.tune, size: 18),
                    label: const Text('Открыть настройки'),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      children: [
        if (blocks.clock) ...[
          _buildClockCard(p, pad, radius),
          const SizedBox(height: 12),
        ],
        if (blocks.countdown) ...[
          _buildCountdownHero(p, pad, radius, live),
          const SizedBox(height: 12),
        ],
        if (blocks.lessons) ...[
          _buildLessonsCard(p, pad, live),
          const SizedBox(height: 12),
        ],
        if (blocks.homework)
          _buildHomeworkCard(p, pad, hwLessons, hwDoneCount, hwTargetDay),
      ],
    );
  }

  Widget _buildClockCard(ClassFlowPalette p, double pad, double radius) {
    final is12h = settings.clockFormat == ClockFormat.h12;
    final h = is12h ? (now.hour % 12 == 0 ? 12 : now.hour % 12) : now.hour;
    final timeStr =
        '${h.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';
    final secStr = now.second.toString().padLeft(2, '0');
    final period = is12h ? (now.hour >= 12 ? ' PM' : ' AM') : '';

    return Card(
      child: Padding(
        padding: EdgeInsets.all(pad),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _formatDateRu(now),
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: p.textSecondary,
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Text(
                      timeStr,
                      style: TextStyle(
                        fontSize: 34,
                        fontWeight: FontWeight.w700,
                        color: p.textPrimary,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                    if (settings.showClockSeconds)
                      Text(
                        ':$secStr',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w600,
                          color: p.accent,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    if (period.isNotEmpty)
                      Text(
                        period,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: p.textSecondary,
                        ),
                      ),
                  ],
                ),
              ],
            ),
            if (settings.nickname.trim().isNotEmpty)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: p.surfaceElevated,
                  borderRadius: BorderRadius.circular(radius / 2),
                  border: Border.all(color: p.border),
                ),
                child: Text(
                  settings.nickname.trim(),
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: p.textPrimary,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildCountdownHero(
    ClassFlowPalette p,
    double pad,
    double radius,
    LiveScheduleStatus live,
  ) {
    final isBreak = live.kind == ScheduleKind.breakTime;
    final gradColors = isBreak
        ? [const Color(0xFF0E8F6B), const Color(0xFF0A5E4B)]
        : [
            Color.lerp(p.accent, const Color(0xFF161024), 0.25)!,
            Color.lerp(p.accent, const Color(0xFF0B0912), 0.55)!,
          ];

    return Container(
      padding: EdgeInsets.all(pad),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: gradColors,
        ),
        borderRadius: BorderRadius.circular(radius),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      live.kicker.toUpperCase(),
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.8,
                        color: Colors.white.withOpacity(0.8),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      live.headline,
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      live.detailLine,
                      style: TextStyle(
                        fontSize: 13,
                        color: Colors.white.withOpacity(0.88),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              SizedBox(
                width: 108,
                height: 108,
                child: CustomPaint(
                  painter: _RingPainter(
                    progress: live.progress / 100.0,
                    trackColor: Colors.white.withOpacity(0.2),
                    progressColor: Colors.white,
                  ),
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          live.remainingSeconds > 0
                              ? formatMMSS(live.remainingSeconds)
                              : '${live.progress}%',
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                            fontFeatures: [FontFeature.tabularFigures()],
                          ),
                        ),
                        Text(
                          live.ringLabel,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 9.5,
                            color: Colors.white.withOpacity(0.8),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: Colors.black.withOpacity(0.22),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(live.leftStatLabel,
                          style: TextStyle(
                              fontSize: 11,
                              color: Colors.white.withOpacity(0.7))),
                      Text(
                        formatHHMMDisplay(live.leftStatValue, settings.clockFormat),
                        style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: Colors.white),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(live.rightStatLabel,
                          style: TextStyle(
                              fontSize: 11,
                              color: Colors.white.withOpacity(0.7))),
                      Text(
                        formatHHMMDisplay(live.rightStatValue, settings.clockFormat),
                        style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: Colors.white),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLessonsCard(
      ClassFlowPalette p, double pad, LiveScheduleStatus live) {
    final nowSec = now.hour * 3600 + now.minute * 60 + now.second;
    return Card(
      child: Padding(
        padding: EdgeInsets.all(pad),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Уроки сегодня',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: p.textPrimary,
                  ),
                ),
                TextButton(
                  onPressed: () => onNavigateTab(TabId.schedule),
                  child: const Text('Все дни →'),
                ),
              ],
            ),
            if (live.todayLessons.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Text(
                  'На сегодня уроков нет.',
                  style: TextStyle(fontSize: 13, color: p.textSecondary),
                ),
              )
            else
              ...live.todayLessons.map((lesson) {
                final startSec = parseTimeToSeconds(lesson.startTime);
                final endSec = parseTimeToSeconds(lesson.endTime);
                final isCurrent = nowSec >= startSec && nowSec < endSec;
                final isDone = nowSec >= endSec;
                return Container(
                  margin: const EdgeInsets.only(top: 8),
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  decoration: BoxDecoration(
                    color: isCurrent
                        ? p.accent.withOpacity(0.14)
                        : p.surfaceElevated,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: isCurrent ? p.accent : p.border,
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 26,
                        height: 26,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: isCurrent ? p.accent : p.surface,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          '${lesson.number}',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: isCurrent ? p.accentFg : p.textPrimary,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              lesson.subject,
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: isDone ? p.textSecondary : p.textPrimary,
                              ),
                            ),
                            Text(
                              '${formatHHMMDisplay(lesson.startTime, settings.clockFormat)} – ${formatHHMMDisplay(lesson.endTime, settings.clockFormat)}${lesson.room.isNotEmpty ? ' · ${lesson.room}' : ''}',
                              style: TextStyle(
                                  fontSize: 12, color: p.textSecondary),
                            ),
                          ],
                        ),
                      ),
                      if (isCurrent)
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: p.accent,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            'Сейчас',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: p.accentFg,
                            ),
                          ),
                        ),
                    ],
                  ),
                );
              }),
          ],
        ),
      ),
    );
  }

  Widget _buildHomeworkCard(
    ClassFlowPalette p,
    double pad,
    List<LessonItem> hwLessons,
    int hwDoneCount,
    WeekdayKey hwTargetDay,
  ) {
    return Card(
      child: Padding(
        padding: EdgeInsets.all(pad),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Icon(Icons.menu_book_rounded, size: 18, color: p.accent),
                    const SizedBox(width: 8),
                    Text(
                      'Домашние задания',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: p.textPrimary,
                      ),
                    ),
                  ],
                ),
                if (hwLessons.isNotEmpty)
                  Text(
                    '$hwDoneCount / ${hwLessons.length}',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: p.accent,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            if (hwLessons.isEmpty)
              Text(
                'Домашних заданий нет — можно отдыхать!',
                style: TextStyle(fontSize: 13, color: p.textSecondary),
              )
            else
              ...hwLessons.map((lesson) {
                return InkWell(
                  borderRadius: BorderRadius.circular(10),
                  onTap: () => onToggleHomework(hwTargetDay, lesson.id),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          lesson.done
                              ? Icons.check_circle
                              : Icons.radio_button_unchecked,
                          color: lesson.done ? p.accent : p.textSecondary,
                          size: 22,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                lesson.subject,
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: p.textPrimary,
                                  decoration: lesson.done
                                      ? TextDecoration.lineThrough
                                      : null,
                                ),
                              ),
                              Text(
                                lesson.homework,
                                style: TextStyle(
                                  fontSize: 12.5,
                                  color: p.textSecondary,
                                  decoration: lesson.done
                                      ? TextDecoration.lineThrough
                                      : null,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }),
          ],
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  final double progress;
  final Color trackColor;
  final Color progressColor;

  const _RingPainter({
    required this.progress,
    required this.trackColor,
    required this.progressColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (math.min(size.width, size.height) / 2) - 6;
    const stroke = 7.0;

    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke;

    final progPaint = Paint()
      ..color = progressColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;

    canvas.drawCircle(center, radius, trackPaint);
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      2 * math.pi * progress.clamp(0.0, 1.0),
      false,
      progPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _RingPainter oldDelegate) =>
      oldDelegate.progress != progress;
}
