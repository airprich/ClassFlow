import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../models/classflow_models.dart';
import '../theme/palettes.dart';
import '../utils/app_l10n.dart';
import '../utils/schedule_timer.dart';
import '../utils/theme_helper.dart';
import '../widgets/glass_card.dart';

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

  String _formatDate(DateTime d, AppL10n l) {
    if (l.isEn) {
      const weekdays = [
        'Monday',
        'Tuesday',
        'Wednesday',
        'Thursday',
        'Friday',
        'Saturday',
        'Sunday',
      ];
      const months = [
        'Jan',
        'Feb',
        'Mar',
        'Apr',
        'May',
        'Jun',
        'Jul',
        'Aug',
        'Sep',
        'Oct',
        'Nov',
        'Dec',
      ];
      return '${weekdays[d.weekday - 1]}, ${months[d.month - 1]} ${d.day}';
    }
    if (l.isKk) {
      const weekdays = [
        'Дүйсенбі',
        'Сейсенбі',
        'Сәрсенбі',
        'Бейсенбі',
        'Жұма',
        'Сенбі',
        'Жексенбі',
      ];
      const months = [
        'қаңтар',
        'ақпан',
        'наурыз',
        'сәуір',
        'мамыр',
        'маусым',
        'шілде',
        'тамыз',
        'қыркүйек',
        'қазан',
        'қараша',
        'желтоқсан',
      ];
      return '${weekdays[d.weekday - 1]}, ${d.day} ${months[d.month - 1]}';
    }
    if (l.isUk) {
      const weekdays = [
        'Понеділок',
        'Вівторок',
        'Середа',
        'Четвер',
        'Пʼятниця',
        'Субота',
        'Неділя',
      ];
      const months = [
        'січня',
        'лютого',
        'березня',
        'квітня',
        'травня',
        'червня',
        'липня',
        'серпня',
        'вересня',
        'жовтня',
        'листопада',
        'грудня',
      ];
      return '${weekdays[d.weekday - 1]}, ${d.day} ${months[d.month - 1]}';
    }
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
    final p = activePalette(settings,
        platformBrightness: MediaQuery.platformBrightnessOf(context));
    final live = computeLiveScheduleStatus(now, schedule, bells,
        language: settings.language);
    final todayKey = getTodayWeekdayKey(now);
    final hwTargetDay = todayKey ?? WeekdayKey.mon;

    final hwLessons = List<LessonItem>.from(schedule[hwTargetDay] ?? [])
      ..retainWhere((l) => l.homework.trim().isNotEmpty)
      ..sort((a, b) => a.number.compareTo(b.number));
    final hwDoneCount = hwLessons.where((l) => l.done).length;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      children: [
        _buildClockCard(p),
        const SizedBox(height: 12),
        _buildCountdownHero(p, live),
        const SizedBox(height: 12),
        _buildLessonsCard(p, live),
        const SizedBox(height: 12),
        _buildHomeworkCard(p, hwLessons, hwDoneCount, hwTargetDay),
      ],
    );
  }

  Widget _buildClockCard(ThemePalette p) {
    final is12h = settings.clockFormat == ClockFormat.h12;
    final h = is12h ? (now.hour % 12 == 0 ? 12 : now.hour % 12) : now.hour;
    final timeStr =
        '${h.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';
    final secStr = now.second.toString().padLeft(2, '0');
    final period = is12h ? (now.hour >= 12 ? ' PM' : ' AM') : '';
    final nick = settings.nickname.trim();

    return GlassCard(
      settings: settings.themeSettings,
      palette: p,
      padding: const EdgeInsets.all(kCardPadding),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _formatDate(now, settings.l10n),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: p.muted,
                  ),
                ),
                const SizedBox(height: 4),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Text(
                        timeStr,
                        style: TextStyle(
                          fontSize: 38,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.5,
                          color: p.onBg,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                      if (settings.showClockSeconds)
                        Text(
                          ':$secStr',
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w700,
                            color: p.readableAccent,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      if (period.isNotEmpty)
                        Text(
                          period,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: p.muted,
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          if (nick.isNotEmpty) ...[
            const SizedBox(width: 12),
            Flexible(
              flex: 0,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 112),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: p.inset,
                    borderRadius: BorderRadius.circular(
                        settings.themeSettings.radiusValue(10)),
                    border: Border.all(color: p.borderSubtle),
                  ),
                  child: Text(
                    nick,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: p.onBg,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildCountdownHero(ThemePalette p, LiveScheduleStatus live) {
    final List<Color> gradColors = switch (live.kind) {
      ScheduleKind.lesson => [p.lessonA, p.lessonB],
      ScheduleKind.breakTime => [p.breakA, p.breakB],
      ScheduleKind.before => [p.beforeA, p.beforeB],
      ScheduleKind.after || ScheduleKind.weekend => [p.idleA, p.idleB],
    };

    final radius = BorderRadius.circular(settings.themeSettings.radiusValue(20));
    final isBar = settings.timerStyle == TimerStyle.bar;

    final kickerText = settings.showRoom
        ? live.kicker
        : live.kicker.split(' · ').first;

    return AnimatedContainer(
      duration: settings.themeSettings.animDuration(260),
      padding: const EdgeInsets.all(kCardPadding),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: gradColors,
        ),
        borderRadius: radius,
        boxShadow: [
          BoxShadow(
            color: gradColors.first.withValues(alpha: p.dark ? 0.25 : 0.18),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (isBar) ...[
            Row(
              children: [
                Expanded(
                  child: Text(
                    kickerText.toUpperCase(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.8,
                      color: Colors.white.withValues(alpha: 0.85),
                    ),
                  ),
                ),
                Text(
                  live.ringLabel,
                  style: TextStyle(
                    fontSize: 11,
                    color: Colors.white.withValues(alpha: 0.85),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                Expanded(
                  child: Text(
                    live.headline,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 21,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                      height: 1.15,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  live.remainingSeconds > 0
                      ? formatMMSS(live.remainingSeconds)
                      : '${live.progress}%',
                  style: const TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              live.detailLine,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 13,
                color: Colors.white.withValues(alpha: 0.90),
              ),
            ),
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(50),
              child: LinearProgressIndicator(
                value: (live.progress / 100.0).clamp(0.0, 1.0),
                minHeight: 8,
                backgroundColor: Colors.white.withValues(alpha: 0.24),
                valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
              ),
            ),
          ] else ...[
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        kickerText.toUpperCase(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.8,
                          color: Colors.white.withValues(alpha: 0.85),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        live.headline,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 21,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                          height: 1.15,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        live.detailLine,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13,
                          color: Colors.white.withValues(alpha: 0.90),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                SizedBox(
                  width: 104,
                  height: 104,
                  child: CustomPaint(
                    painter: _RingPainter(
                      progress: live.progress / 100.0,
                      trackColor: Colors.white.withValues(alpha: 0.24),
                      progressColor: Colors.white,
                    ),
                    child: Center(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                live.remainingSeconds > 0
                                    ? formatMMSS(live.remainingSeconds)
                                    : '${live.progress}%',
                                style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w800,
                                  color: Colors.white,
                                  fontFeatures: [FontFeature.tabularFigures()],
                                ),
                              ),
                            ),
                            Text(
                              live.ringLabel,
                              maxLines: 2,
                              textAlign: TextAlign.center,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 9.5,
                                height: 1.1,
                                color: Colors.white.withValues(alpha: 0.86),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.22),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        live.leftStatLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11,
                          color: Colors.white.withValues(alpha: 0.78),
                        ),
                      ),
                      Text(
                        formatHHMMDisplay(
                            live.leftStatValue, settings.clockFormat),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        live.rightStatLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11,
                          color: Colors.white.withValues(alpha: 0.78),
                        ),
                      ),
                      Text(
                        formatHHMMDisplay(
                            live.rightStatValue, settings.clockFormat),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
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

  Widget _buildLessonsCard(ThemePalette p, LiveScheduleStatus live) {
    final l = settings.l10n;
    final nowSec = now.hour * 3600 + now.minute * 60 + now.second;
    return GlassCard(
      settings: settings.themeSettings,
      palette: p,
      padding: const EdgeInsets.all(kCardPadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  l.t('Уроки сегодня', 'Today\'s classes'),
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: p.onBg,
                  ),
                ),
              ),
              TextButton(
                onPressed: () => onNavigateTab(TabId.schedule),
                child: Text(
                  l.t('Все дни →', 'All days →'),
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: p.readableAccent,
                  ),
                ),
              ),
            ],
          ),
          if (live.todayLessons.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Text(
                l.t('На сегодня уроков нет.', 'No classes today.'),
                style: TextStyle(fontSize: 13, color: p.muted),
              ),
            )
          else
            ...live.todayLessons.map((lesson) {
              final startSec = parseTimeToSeconds(lesson.startTime);
              final endSec = parseTimeToSeconds(lesson.endTime);
              final isCurrent = nowSec >= startSec && nowSec < endSec;
              final isDone = nowSec >= endSec;
              final roomText = settings.showRoom && lesson.room.isNotEmpty
                  ? ' · ${lesson.room}'
                  : '';
              return Container(
                margin: const EdgeInsets.only(top: 8),
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: isCurrent
                      ? p.accent.withValues(alpha: p.dark ? 0.18 : 0.12)
                      : p.inset,
                  borderRadius: BorderRadius.circular(
                      settings.themeSettings.radiusValue(12)),
                  border: Border.all(
                    color: isCurrent ? p.accent : p.borderSubtle,
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 28,
                      height: 28,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: isCurrent ? p.accent : p.surfaceSolid,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        '${lesson.number}',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: isCurrent ? p.accentFg : p.onBg,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            lesson.subject,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: isDone ? p.muted : p.onBg,
                            ),
                          ),
                          Text(
                            '${formatHHMMDisplay(lesson.startTime, settings.clockFormat)} – ${formatHHMMDisplay(lesson.endTime, settings.clockFormat)}$roomText',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontSize: 12, color: p.muted),
                          ),
                        ],
                      ),
                    ),
                    if (isCurrent) ...[
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: p.accent,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          l.t('Сейчас', 'Now'),
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: p.accentFg,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              );
            }),
        ],
      ),
    );
  }

  Widget _buildHomeworkCard(
    ThemePalette p,
    List<LessonItem> hwLessons,
    int hwDoneCount,
    WeekdayKey hwTargetDay,
  ) {
    final l = settings.l10n;
    return GlassCard(
      settings: settings.themeSettings,
      palette: p,
      padding: const EdgeInsets.all(kCardPadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.menu_book_rounded, size: 18, color: p.readableAccent),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  l.t('Домашние задания', 'Homework'),
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: p.onBg,
                  ),
                ),
              ),
              if (hwLessons.isNotEmpty)
                Text(
                  '$hwDoneCount / ${hwLessons.length}',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: p.readableAccent,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          if (hwLessons.isEmpty)
            Text(
              l.t('Домашних заданий нет — можно отдыхать!',
                  'No homework — time to relax!'),
              style: TextStyle(fontSize: 13, color: p.muted),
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
                        color: lesson.done ? p.readableAccent : p.muted,
                        size: 22,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              lesson.subject,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w600,
                                color: p.onBg,
                                decoration: lesson.done
                                    ? TextDecoration.lineThrough
                                    : null,
                              ),
                            ),
                            Text(
                              lesson.homework,
                              style: TextStyle(
                                fontSize: 12.5,
                                color: p.muted,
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
