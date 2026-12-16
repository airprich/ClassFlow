package com.classflow.classflow.widget

import android.app.AlarmManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import org.json.JSONArray
import org.json.JSONObject
import java.util.Calendar

data class WLesson(
    val number: Int,
    val startTime: String,
    val endTime: String,
    val subject: String,
    val room: String
)

data class WStatus(
    val kind: String, // "lesson", "break", "before", "after", "weekend"
    val title: String,
    val subtitle: String,
    val ringLabel: String,
    val nextLabel: String,
    val room: String,
    val remainingMs: Long,
    val progress: Int,
    val todayLessons: List<WLesson>,
    val nextBoundaryMs: Long
)

data class WThemeConfig(
    val style: String,
    val bgMode: String,
    val alpha: Float,
    val textScale: Float,
    val textColor: Int,
    val showRoom: Boolean,
    val showNext: Boolean,
    val showProgress: Boolean,
    val language: String = "ru"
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

    fun loadTheme(context: Context): WThemeConfig {
        val prefs = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
        val raw = prefs.getString("themeJson", null)
            ?: return WThemeConfig("neon", "gradient", 1f, 1f, 0, true, true, true)
        return try {
            val obj = JSONObject(raw)
            val appShowRoom = obj.optBoolean("appShowRoom", true)
            val widgetShowRoom = obj.optBoolean("widgetShowRoom", true)
            WThemeConfig(
                style = obj.optString("widgetStyle", "neon"),
                bgMode = obj.optString("widgetBg", "gradient"),
                alpha = obj.optDouble("widgetAlpha", 1.0).toFloat().coerceIn(0.2f, 1f),
                textScale = obj.optDouble("widgetTextScale", 1.0).toFloat().coerceIn(0.8f, 1.3f),
                textColor = obj.optInt("widgetTextColor", 0),
                showRoom = appShowRoom && widgetShowRoom,
                showNext = obj.optBoolean("widgetShowNext", true),
                showProgress = obj.optBoolean("widgetShowProgress", true),
                language = obj.optString("appLanguage", "ru")
            )
        } catch (_: Exception) {
            WThemeConfig("neon", "gradient", 1f, 1f, 0, true, true, true)
        }
    }

    fun computeStatus(context: Context): WStatus {
        val prefs = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
        val schedRaw = prefs.getString("scheduleJson", null)
        val bellsRaw = prefs.getString("bellsJson", null)
        val isEn = loadTheme(context).language == "en"
        fun t(ru: String, en: String) = if (isEn) en else ru

        val cal = Calendar.getInstance()
        val dayKey = when (cal.get(Calendar.DAY_OF_WEEK)) {
            Calendar.MONDAY -> "mon"
            Calendar.TUESDAY -> "tue"
            Calendar.WEDNESDAY -> "wed"
            Calendar.THURSDAY -> "thu"
            Calendar.FRIDAY -> "fri"
            Calendar.SATURDAY -> "sat"
            else -> null
        }

        if (dayKey == null) {
            return WStatus(
                kind = "weekend",
                title = t("Выходной", "Day off"),
                subtitle = t("Сегодня уроков нет", "No classes today"),
                ringLabel = t("отдых", "rest"),
                nextLabel = t("Хорошего отдыха!", "Enjoy your day!"),
                room = "",
                remainingMs = 0L,
                progress = 100,
                todayLessons = emptyList(),
                nextBoundaryMs = nextDayStartMs(cal)
            )
        }

        val lessons = mutableListOf<WLesson>()
        if (schedRaw != null) {
            try {
                val obj = JSONObject(schedRaw)
                val arr = obj.optJSONArray(dayKey)
                if (arr != null) {
                    for (i in 0 until arr.length()) {
                        val item = arr.getJSONObject(i)
                        lessons.add(
                            WLesson(
                                number = item.optInt("number", i + 1),
                                startTime = item.optString("startTime", "08:30"),
                                endTime = item.optString("endTime", "09:15"),
                                subject = item.optString("subject", t("Урок", "Lesson")),
                                room = item.optString("room", "")
                            )
                        )
                    }
                }
            } catch (_: Exception) {}
        }

        if (lessons.isEmpty() && bellsRaw != null) {
            try {
                val arr = JSONArray(bellsRaw)
                for (i in 0 until arr.length()) {
                    val b = arr.getJSONObject(i)
                    val num = b.optInt("number", i + 1)
                    lessons.add(
                        WLesson(num, b.optString("startTime", "08:30"), b.optString("endTime", "09:15"), t("$num урок", "Lesson $num"), "")
                    )
                }
            } catch (_: Exception) {}
        }

        lessons.sortWith(compareBy({ toSec(it.startTime) }, { it.number }))
        if (lessons.isEmpty()) {
            return WStatus(
                kind = "after",
                title = t("Нет уроков", "No classes"),
                subtitle = t("Свободный день", "Free day"),
                ringLabel = t("свободно", "free"),
                nextLabel = t("Добавьте уроки в приложении", "Add classes in the app"),
                room = "",
                remainingMs = 0L,
                progress = 0,
                todayLessons = emptyList(),
                nextBoundaryMs = nextDayStartMs(cal)
            )
        }

        val nowSec = cal.get(Calendar.HOUR_OF_DAY) * 3600 + cal.get(Calendar.MINUTE) * 60 + cal.get(Calendar.SECOND)
        val first = lessons.first()
        val last = lessons.last()
        val firstStart = toSec(first.startTime)
        val lastEnd = toSec(last.endTime)

        if (nowSec < firstStart) {
            val remSec = (firstStart - nowSec).toLong()
            return WStatus(
                kind = "before",
                title = first.subject,
                subtitle = t("до начала урока", "until class starts"),
                ringLabel = t("до начала урока", "until class starts"),
                nextLabel = t("Начало в ${first.startTime}", "Starts at ${first.startTime}"),
                room = first.room,
                remainingMs = remSec * 1000L,
                progress = 0,
                todayLessons = lessons,
                nextBoundaryMs = System.currentTimeMillis() + remSec * 1000L
            )
        }

        if (nowSec >= lastEnd) {
            return WStatus(
                kind = "after",
                title = t("Уроки закончились", "Classes are over"),
                subtitle = t("Последний звонок в ${last.endTime}", "Last bell at ${last.endTime}"),
                ringLabel = t("на сегодня всё", "all done"),
                nextLabel = t("Всего уроков: ${lessons.size}", "Total classes: ${lessons.size}"),
                room = "",
                remainingMs = 0L,
                progress = 100,
                todayLessons = lessons,
                nextBoundaryMs = nextDayStartMs(cal)
            )
        }

        for (i in lessons.indices) {
            val cur = lessons[i]
            val s = toSec(cur.startTime)
            val e = toSec(cur.endTime)
            val next = if (i + 1 < lessons.size) lessons[i + 1] else null

            if (nowSec in s until e) {
                val remSec = (e - nowSec).toLong()
                val total = (e - s).coerceAtLeast(1)
                val prog = (((nowSec - s).toFloat() / total) * 100).toInt().coerceIn(0, 100)
                val ringLbl = if (next != null) {
                    t("до конца урока", "until class ends")
                } else {
                    t("до конца дня", "until day ends")
                }
                return WStatus(
                    kind = "lesson",
                    title = cur.subject,
                    subtitle = ringLbl,
                    ringLabel = ringLbl,
                    nextLabel = if (next != null) {
                        t("Далее: ${next.subject} (${next.startTime})", "Next: ${next.subject} (${next.startTime})")
                    } else {
                        t("Последний урок", "Last class")
                    },
                    room = cur.room,
                    remainingMs = remSec * 1000L,
                    progress = prog,
                    todayLessons = lessons,
                    nextBoundaryMs = System.currentTimeMillis() + remSec * 1000L
                )
            }

            if (next != null) {
                val ns = toSec(next.startTime)
                if (nowSec in e until ns) {
                    val remSec = (ns - nowSec).toLong()
                    val total = (ns - e).coerceAtLeast(1)
                    val prog = (((nowSec - e).toFloat() / total) * 100).toInt().coerceIn(0, 100)
                    return WStatus(
                        kind = "break",
                        title = t("Перемена", "Break"),
                        subtitle = t("до конца перемены", "until break ends"),
                        ringLabel = t("до конца перемены", "until break ends"),
                        nextLabel = t("Далее: ${next.subject} (${next.startTime})", "Next: ${next.subject} (${next.startTime})"),
                        room = next.room,
                        remainingMs = remSec * 1000L,
                        progress = prog,
                        todayLessons = lessons,
                        nextBoundaryMs = System.currentTimeMillis() + remSec * 1000L
                    )
                }
            }
        }

        return WStatus("after", t("Уроки закончились", "Classes are over"), "", t("на сегодня всё", "all done"), "", "", 0L, 100, lessons, nextDayStartMs(cal))
    }

    fun scheduleBoundaryUpdate(context: Context, triggerAtMs: Long) {
        val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as? AlarmManager ?: return
        val intent = Intent(context, WidgetEventReceiver::class.java).apply {
            action = "com.classflow.classflow.WIDGET_TICK"
        }
        val pi = PendingIntent.getBroadcast(
            context,
            1001,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
        alarmManager.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, triggerAtMs + 500L, pi)
    }

    private fun toSec(hhmm: String): Int {
        val parts = hhmm.split(":")
        val h = parts.getOrNull(0)?.toIntOrNull() ?: 0
        val m = parts.getOrNull(1)?.toIntOrNull() ?: 0
        return h * 3600 + m * 60
    }

    private fun nextDayStartMs(now: Calendar): Long {
        val next = (now.clone() as Calendar).apply {
            add(Calendar.DAY_OF_YEAR, 1)
            set(Calendar.HOUR_OF_DAY, 0)
            set(Calendar.MINUTE, 1)
            set(Calendar.SECOND, 0)
        }
        return next.timeInMillis
    }
}
