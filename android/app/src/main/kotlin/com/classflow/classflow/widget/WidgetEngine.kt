package com.classflow.classflow.widget

import android.app.AlarmManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.os.Build
import org.json.JSONArray
import org.json.JSONObject
import java.util.Calendar
import java.util.Locale

enum class WidgetPhase { BEFORE, LESSON, BREAK, DONE, NO_LESSONS }

data class WLesson(
    val number: Int,
    val startTime: String,
    val endTime: String,
    val startSec: Int,
    val endSec: Int,
    val subject: String,
    val room: String
)

data class WClassState(
    val phase: WidgetPhase,
    val current: WLesson?,
    val next: WLesson?,
    val nextDayName: String,
    val nextDayOffset: Int, // 0 = today, 1 = tomorrow, >=2 = future day
    val secondsLeft: Long,
    val secondsToNext: Long,
    val progress: Float,
    val dayEnd: String?,
    val todayLessons: List<WLesson>,
    val nextBoundaryMs: Long
)

object WidgetEngine {
    private const val PREFS = "classflow_widgets_prefs"

    fun saveData(context: Context, scheduleJson: String, bellsJson: String, themeJson: String) {
        context.getSharedPreferences(PREFS, Context.MODE_PRIVATE).edit()
            .putString("scheduleJson", scheduleJson)
            .putString("bellsJson", bellsJson)
            .putString("themeJson", themeJson)
            .apply()
    }

    fun loadLook(context: Context): WidgetLook {
        val prefs = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
        return WidgetLook.fromJson(prefs.getString("themeJson", null))
    }

    fun computeState(context: Context, lang: String): WClassState {
        val prefs = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
        val schedRaw = prefs.getString("scheduleJson", null)
        val bellsRaw = prefs.getString("bellsJson", null)

        val cal = Calendar.getInstance()
        val todayLessons = loadLessonsForCal(cal, schedRaw, bellsRaw, lang)
        val nowSec = cal.get(Calendar.HOUR_OF_DAY) * 3600 +
            cal.get(Calendar.MINUTE) * 60 +
            cal.get(Calendar.SECOND)
        val dayEnd = todayLessons.lastOrNull()?.endTime

        fun upcomingNext(startOffset: Int): Triple<WLesson?, Int, String> {
            for (d in startOffset..7) {
                val c = (cal.clone() as Calendar).apply { add(Calendar.DAY_OF_YEAR, d) }
                val list = loadLessonsForCal(c, schedRaw, bellsRaw, lang)
                if (list.isNotEmpty()) {
                    return Triple(list.first(), d, shortDayName(c, lang))
                }
            }
            return Triple(null, 0, "")
        }

        if (todayLessons.isNotEmpty()) {
            val first = todayLessons.first()
            val last = todayLessons.last()

            if (nowSec < first.startSec) {
                val remSec = (first.startSec - nowSec).toLong().coerceAtLeast(0L)
                return WClassState(
                    phase = WidgetPhase.BEFORE,
                    current = null,
                    next = first,
                    nextDayName = "",
                    nextDayOffset = 0,
                    secondsLeft = remSec,
                    secondsToNext = remSec,
                    progress = 0f,
                    dayEnd = dayEnd,
                    todayLessons = todayLessons,
                    nextBoundaryMs = System.currentTimeMillis() + remSec * 1000L + 300L
                )
            }

            for (i in todayLessons.indices) {
                val cur = todayLessons[i]
                val nextSame = if (i + 1 < todayLessons.size) todayLessons[i + 1] else null
                if (nowSec in cur.startSec until cur.endSec) {
                    val remSec = (cur.endSec - nowSec).toLong().coerceAtLeast(0L)
                    val total = (cur.endSec - cur.startSec).coerceAtLeast(1).toFloat()
                    val prog = ((nowSec - cur.startSec).toFloat() / total).coerceIn(0f, 1f)
                    val (nxt, offset, dName) = if (nextSame != null) {
                        Triple(nextSame, 0, "")
                    } else {
                        upcomingNext(1)
                    }
                    val secsToNext = if (nextSame != null) {
                        (nextSame.startSec - nowSec).toLong().coerceAtLeast(0L)
                    } else 0L
                    return WClassState(
                        phase = WidgetPhase.LESSON,
                        current = cur,
                        next = nxt,
                        nextDayName = dName,
                        nextDayOffset = offset,
                        secondsLeft = remSec,
                        secondsToNext = secsToNext,
                        progress = prog,
                        dayEnd = dayEnd,
                        todayLessons = todayLessons,
                        nextBoundaryMs = System.currentTimeMillis() + remSec * 1000L + 300L
                    )
                }

                if (nextSame != null && nowSec in cur.endSec until nextSame.startSec) {
                    val remSec = (nextSame.startSec - nowSec).toLong().coerceAtLeast(0L)
                    val total = (nextSame.startSec - cur.endSec).coerceAtLeast(1).toFloat()
                    val prog = ((nowSec - cur.endSec).toFloat() / total).coerceIn(0f, 1f)
                    return WClassState(
                        phase = WidgetPhase.BREAK,
                        current = null,
                        next = nextSame,
                        nextDayName = "",
                        nextDayOffset = 0,
                        secondsLeft = remSec,
                        secondsToNext = remSec,
                        progress = prog,
                        dayEnd = dayEnd,
                        todayLessons = todayLessons,
                        nextBoundaryMs = System.currentTimeMillis() + remSec * 1000L + 300L
                    )
                }
            }

            // All lessons today finished
            val (nxt, offset, dName) = upcomingNext(1)
            return WClassState(
                phase = WidgetPhase.DONE,
                current = null,
                next = nxt,
                nextDayName = dName,
                nextDayOffset = offset,
                secondsLeft = 0L,
                secondsToNext = 0L,
                progress = 1f,
                dayEnd = dayEnd,
                todayLessons = todayLessons,
                nextBoundaryMs = nextDayStartMs(cal)
            )
        }

        // No lessons today
        val (nxt, offset, dName) = upcomingNext(1)
        return WClassState(
            phase = WidgetPhase.NO_LESSONS,
            current = null,
            next = nxt,
            nextDayName = dName,
            nextDayOffset = offset,
            secondsLeft = 0L,
            secondsToNext = 0L,
            progress = 0f,
            dayEnd = null,
            todayLessons = emptyList(),
            nextBoundaryMs = nextDayStartMs(cal)
        )
    }

    private fun loadLessonsForCal(
        cal: Calendar,
        schedRaw: String?,
        bellsRaw: String?,
        lang: String
    ): List<WLesson> {
        val dayKey = when (cal.get(Calendar.DAY_OF_WEEK)) {
            Calendar.MONDAY -> "mon"
            Calendar.TUESDAY -> "tue"
            Calendar.WEDNESDAY -> "wed"
            Calendar.THURSDAY -> "thu"
            Calendar.FRIDAY -> "fri"
            Calendar.SATURDAY -> "sat"
            else -> null
        } ?: return emptyList()

        val lessons = mutableListOf<WLesson>()
        if (!schedRaw.isNullOrBlank()) {
            try {
                val obj = JSONObject(schedRaw)
                val arr = obj.optJSONArray(dayKey)
                if (arr != null) {
                    for (i in 0 until arr.length()) {
                        val item = arr.getJSONObject(i)
                        val st = item.optString("startTime", "08:30")
                        val en = item.optString("endTime", "09:15")
                        lessons.add(
                            WLesson(
                                number = item.optInt("number", i + 1),
                                startTime = st,
                                endTime = en,
                                startSec = toSec(st),
                                endSec = toSec(en),
                                subject = item.optString(
                                    "subject",
                                    when (lang) {
                                        "en" -> "Lesson"
                                        "kk" -> "Сабақ"
                                        else -> "Урок"
                                    }
                                ),
                                room = item.optString("room", "")
                            )
                        )
                    }
                }
            } catch (_: Exception) {}
        }

        if (lessons.isEmpty() && !bellsRaw.isNullOrBlank()) {
            try {
                val arr = JSONArray(bellsRaw)
                for (i in 0 until arr.length()) {
                    val b = arr.getJSONObject(i)
                    val num = b.optInt("number", i + 1)
                    val st = b.optString("startTime", "08:30")
                    val en = b.optString("endTime", "09:15")
                    lessons.add(
                        WLesson(
                            number = num,
                            startTime = st,
                            endTime = en,
                            startSec = toSec(st),
                            endSec = toSec(en),
                            subject = when (lang) {
                                "en" -> "Lesson $num"
                                "kk" -> "$num-сабақ"
                                else -> "$num урок"
                            },
                            room = ""
                        )
                    )
                }
            } catch (_: Exception) {}
        }

        lessons.sortWith(compareBy({ it.startSec }, { it.number }))
        return lessons
    }

    private fun shortDayName(cal: Calendar, lang: String): String = when (cal.get(Calendar.DAY_OF_WEEK)) {
        Calendar.MONDAY -> when (lang) { "en" -> "Mon"; "kk" -> "Дс"; else -> "Пн" }
        Calendar.TUESDAY -> when (lang) { "en" -> "Tue"; "kk" -> "Сс"; else -> "Вт" }
        Calendar.WEDNESDAY -> when (lang) { "en" -> "Wed"; "kk" -> "Ср"; else -> "Ср" }
        Calendar.THURSDAY -> when (lang) { "en" -> "Thu"; "kk" -> "Бс"; else -> "Чт" }
        Calendar.FRIDAY -> when (lang) { "en" -> "Fri"; "kk" -> "Жм"; else -> "Пт" }
        Calendar.SATURDAY -> when (lang) { "en" -> "Sat"; "kk" -> "Сб"; else -> "Сб" }
        else -> when (lang) { "en" -> "Sun"; "kk" -> "Жк"; "uk" -> "Нд"; else -> "Вс" }
    }

    fun scheduleBoundaryUpdate(context: Context, triggerAtMs: Long) {
        val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as? AlarmManager ?: return
        val intent = Intent(context, WidgetEventReceiver::class.java).apply {
            action = "com.classflow.classflow.WIDGET_TICK"
        }
        val pi = PendingIntent.getBroadcast(
            context,
            101,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
        val now = System.currentTimeMillis()
        val safeTrigger = if (triggerAtMs > 0L) {
            maxOf(triggerAtMs, now + 300L)
        } else {
            now + 15 * 60_000L
        }
        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S && !alarmManager.canScheduleExactAlarms()) {
                alarmManager.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, safeTrigger, pi)
            } else if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                alarmManager.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, safeTrigger, pi)
            } else {
                alarmManager.setExact(AlarmManager.RTC_WAKEUP, safeTrigger, pi)
            }
        } catch (_: SecurityException) {
            alarmManager.set(AlarmManager.RTC_WAKEUP, safeTrigger, pi)
        }

        // Also schedule a 60s refresh tick so progress bars and minute text stay fresh
        val tickPi = PendingIntent.getBroadcast(
            context,
            102,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
        val nextMinute = now + 60_000L
        if (safeTrigger > nextMinute + 2_000L) {
            try {
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                    alarmManager.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, nextMinute, tickPi)
                } else {
                    alarmManager.set(AlarmManager.RTC_WAKEUP, nextMinute, tickPi)
                }
            } catch (_: Exception) {}
        } else {
            alarmManager.cancel(tickPi)
        }
    }

    private fun toSec(hhmm: String): Int {
        val p = hhmm.split(":")
        val h = p.getOrNull(0)?.toIntOrNull() ?: 0
        val m = p.getOrNull(1)?.toIntOrNull() ?: 0
        return h * 3600 + m * 60
    }

    private fun nextDayStartMs(now: Calendar): Long {
        val next = (now.clone() as Calendar).apply {
            add(Calendar.DAY_OF_YEAR, 1)
            set(Calendar.HOUR_OF_DAY, 0)
            set(Calendar.MINUTE, 5)
            set(Calendar.SECOND, 0)
        }
        return next.timeInMillis
    }
}
