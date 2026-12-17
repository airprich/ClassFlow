package com.classflow.classflow.widget

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.res.Configuration
import android.os.SystemClock
import android.text.SpannableString
import android.text.Spanned
import android.text.style.TypefaceSpan
import android.util.TypedValue
import android.view.View
import android.widget.RemoteViews
import com.classflow.classflow.MainActivity
import com.classflow.classflow.R
import java.text.SimpleDateFormat
import java.util.Calendar
import java.util.Locale
import kotlin.math.min

class WideModel(
    val date: String,
    val title: String,
    val remainLabel: String,
    val remainSeconds: Long?,
    val nextLabel: String,
    val nextTitle: String,
    val nextWhen: String,
    val hasNext: Boolean
) {
    companion object {
        private fun tr(lang: String, ru: String, en: String, kk: String, uk: String): String = when (lang) {
            "en" -> en
            "kk" -> kk
            "uk" -> uk
            else -> ru
        }

        fun from(state: WClassState, lang: String): WideModel {
            val loc = when (lang) {
                "en" -> Locale.ENGLISH
                "kk" -> Locale.forLanguageTag("kk")
                "uk" -> Locale.forLanguageTag("uk")
                else -> Locale.forLanguageTag("ru")
            }
            val fmt = SimpleDateFormat("EEE, d MMMM", loc)
            val date = fmt.format(Calendar.getInstance().time).replaceFirstChar { it.uppercase() }
            val n = state.next
            val title: String
            val label: String
            var secs: Long? = null
            var card: WLesson? = n
            when (state.phase) {
                WidgetPhase.BEFORE -> {
                    title = n?.subject ?: tr(lang, "Скоро урок", "Soon", "Жақында сабақ", "Скоро урок")
                    label = tr(lang, "До начала:", "Starts in:", "Басталуына:", "До початку:")
                    secs = state.secondsLeft
                    card = if (n == null) null else state.todayLessons.firstOrNull { it.startSec > n.startSec }
                }
                WidgetPhase.LESSON -> {
                    title = state.current?.subject ?: ""
                    label = tr(lang, "До конца:", "Ends in:", "Соңына дейін:", "До кінця:")
                    secs = state.secondsLeft
                }
                WidgetPhase.BREAK -> {
                    title = tr(lang, "Перемена", "Break", "Үзіліс", "Перерва")
                    label = tr(lang, "До конца:", "Ends in:", "Соңына дейін:", "До кінця:")
                    secs = state.secondsLeft
                }
                WidgetPhase.DONE -> {
                    title = tr(lang, "Уроки закончились", "Classes are over", "Сабақтар аяқталды", "Уроки закінчилися")
                    label = ""
                }
                WidgetPhase.NO_LESSONS -> {
                    title = tr(lang, "Сегодня уроков нет", "No classes today", "Бүгін сабақ жоқ", "Сьогодні уроків немає")
                    label = ""
                }
            }
            val whenText = if (card == null) "" else when {
                state.nextDayOffset == 0 -> card.startTime
                state.nextDayOffset == 1 -> tr(
                    lang,
                    "завтра ${card.startTime}",
                    "tomorrow ${card.startTime}",
                    "ертең ${card.startTime}",
                    "завтра ${card.startTime}"
                )
                else -> "${state.nextDayName} ${card.startTime}"
            }
            return WideModel(
                date = date,
                title = title,
                remainLabel = label,
                remainSeconds = secs,
                nextLabel = tr(lang, "Следующий:", "Next:", "Келесі:", "Наступний:"),
                nextTitle = card?.subject ?: "",
                nextWhen = whenText,
                hasNext = card != null
            )
        }
    }
}

object WidgetUpdater {
    fun updateAll(context: Context) {
        val mgr = AppWidgetManager.getInstance(context)
        val look = WidgetEngine.loadLook(context)
        val state = WidgetEngine.computeState(context, look.language)

        val providers = listOf(
            Widget2x2::class.java,
            Widget4x2::class.java,
            Widget4x4::class.java,
            WidgetLock::class.java
        )
        for (cls in providers) {
            val ids = mgr.getAppWidgetIds(ComponentName(context, cls))
            for (id in ids) {
                val dims = dimsFor(context, mgr, id, cls)
                mgr.updateAppWidget(id, WidgetViews.build(context, cls, state, look, dims))
            }
        }
        WidgetEngine.scheduleBoundaryUpdate(context, state.nextBoundaryMs)
    }

    private fun dimsFor(context: Context, mgr: AppWidgetManager, id: Int, cls: Class<*>): WidgetDims {
        val o = mgr.getAppWidgetOptions(id)
        val minW = o.getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_WIDTH, 0)
        val maxW = o.getInt(AppWidgetManager.OPTION_APPWIDGET_MAX_WIDTH, 0)
        val minH = o.getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_HEIGHT, 0)
        val maxH = o.getInt(AppWidgetManager.OPTION_APPWIDGET_MAX_HEIGHT, 0)
        val isLand = context.resources.configuration.orientation == Configuration.ORIENTATION_LANDSCAPE
        if (minW > 0 && maxW > 0 && minH > 0 && maxH > 0) {
            val w = if (isLand) maxW.toFloat() else minW.toFloat()
            val h = if (isLand) minH.toFloat() else maxH.toFloat()
            return WidgetDims(w.coerceAtLeast(60f), h.coerceAtLeast(44f))
        }
        return when (cls) {
            Widget4x2::class.java -> WidgetDims(320f, 150f)
            Widget4x4::class.java -> WidgetDims(320f, 320f)
            WidgetLock::class.java -> WidgetDims(160f, 70f)
            else -> WidgetDims(150f, 150f)
        }
    }
}

object WidgetViews {

    private class TV(val id: Int, val sp: Float, val primary: Boolean)

    private val TINY = listOf(
        TV(R.id.w_chip, 12f, false),
        TV(R.id.w_title, 17f, true),
        TV(R.id.w_chrono, 30f, true),
        TV(R.id.w_idle, 30f, true),
        TV(R.id.w_caption, 11f, false)
    )

    private val LOCK = listOf(
        TV(R.id.w_chip, 10f, false),
        TV(R.id.w_title, 15f, true),
        TV(R.id.w_chrono, 24f, true),
        TV(R.id.w_idle, 24f, true),
        TV(R.id.w_caption, 11f, false)
    )

    private val WIDE = listOf(
        TV(R.id.w_chip, 12f, false),
        TV(R.id.w_title, 20f, true),
        TV(R.id.w_sub, 12f, false),
        TV(R.id.w_chrono, 34f, true),
        TV(R.id.w_idle, 34f, true),
        TV(R.id.w_caption, 11f, false),
        TV(R.id.w_next, 13f, true)
    )

    private val BIG = listOf(
        TV(R.id.w_chip, 13f, false),
        TV(R.id.w_dayend, 12f, false),
        TV(R.id.w_title, 26f, true),
        TV(R.id.w_sub, 13f, false),
        TV(R.id.w_chrono, 52f, true),
        TV(R.id.w_idle, 52f, true),
        TV(R.id.w_caption, 12f, false),
        TV(R.id.w_next_label, 12f, false),
        TV(R.id.w_next_title, 18f, true),
        TV(R.id.w_next_when, 12f, false),
        TV(R.id.w_list, 13f, true)
    )

    fun build(
        context: Context,
        provider: Class<*>,
        state: WClassState,
        look: WidgetLook,
        dims: WidgetDims
    ): RemoteViews {
        val lang = look.language
        val size = when (provider) {
            Widget4x2::class.java -> 1
            Widget4x4::class.java -> 2
            WidgetLock::class.java -> 3
            else -> 0
        }

        if (size == 1 && look.style != NativeWidgetStyle.CLASSIC) {
            return buildWide(context, WideModel.from(state, lang), look, dims)
        }

        val layout = intArrayOf(R.layout.widget_2x2, R.layout.widget_4x2, R.layout.widget_4x4, R.layout.widget_lock)[size]
        val v = RemoteViews(context.packageName, layout)

        val active = state.phase == WidgetPhase.BEFORE ||
            state.phase == WidgetPhase.LESSON ||
            state.phase == WidgetPhase.BREAK

        val chip: String
        val title: String
        val caption: String
        val colorA: Int
        val colorB: Int
        when (state.phase) {
            WidgetPhase.BEFORE -> {
                chip = tr(lang, "Ожидание", "Waiting", "Күту", "Очікування")
                title = state.next?.subject ?: tr(lang, "Скоро урок", "Soon", "Жақында сабақ", "Скоро урок")
                caption = tr(lang, "до начала урока", "until class starts", "сабақ басталғанша", "до початку уроку")
                colorA = look.beforeA
                colorB = look.beforeB
            }
            WidgetPhase.LESSON -> {
                val num = state.current?.number ?: ""
                chip = tr(lang, "Урок $num", "Lesson $num", "$num-сабақ", "Урок $num")
                title = state.current?.subject ?: ""
                caption = tr(lang, "до конца урока", "until class ends", "сабақ соңына дейін", "до кінця уроку")
                colorA = look.lessonA
                colorB = look.lessonB
            }
            WidgetPhase.BREAK -> {
                chip = tr(lang, "Перемена", "Break", "Үзіліс", "Перерва")
                title = tr(lang, "Перемена", "Break", "Үзіліс", "Перерва")
                caption = tr(lang, "до конца перемены", "until break ends", "үзіліс соңына дейін", "до кінця перерви")
                colorA = look.breakA
                colorB = look.breakB
            }
            WidgetPhase.DONE -> {
                chip = tr(lang, "Завершено", "Done", "Аяқталды", "Завершено")
                title = tr(lang, "Уроки закончились", "Classes are over", "Сабақтар аяқталды", "Уроки закінчилися")
                caption = tr(lang, "На сегодня всё", "All done today", "Бүгінге болды", "На сьогодні все")
                colorA = look.idleA
                colorB = look.idleB
            }
            WidgetPhase.NO_LESSONS -> {
                chip = tr(lang, "Свободно", "Free", "Бос", "Вільно")
                title = tr(lang, "Сегодня уроков нет", "No classes today", "Бүгін сабақ жоқ", "Сьогодні уроків немає")
                caption = tr(lang, "Можно отдыхать", "Enjoy your day", "Демалуға болады", "Можна відпочивати")
                colorA = look.idleA
                colorB = look.idleB
            }
        }

        val bg = if (look.style == NativeWidgetStyle.CLASSIC) {
            WidgetBackground.render(dims, look, colorA, colorB)
        } else {
            StyleArt.background(look.style, dims, look.alpha, RightKind.NONE, false)
        }
        v.setImageViewBitmap(R.id.w_bg, bg)

        val styled = look.style != NativeWidgetStyle.CLASSIC
        val spec = StyleSpecs.of(look.style).recolored(look.customText)

        val primaryColor = if (styled) spec.text else look.textColor
        val secondaryColor = if (styled) spec.sub else (look.textColor and 0x00FFFFFF) or (0xCC shl 24)
        val titleColor = if (styled) spec.title else primaryColor
        val fields = when (size) {
            1 -> WIDE
            2 -> BIG
            3 -> LOCK
            else -> TINY
        }
        for (t in fields) {
            v.setTextViewTextSize(t.id, TypedValue.COMPLEX_UNIT_SP, t.sp * look.textScale)
            val color = when {
                t.id == R.id.w_title -> titleColor
                t.primary -> primaryColor
                else -> secondaryColor
            }
            v.setTextColor(t.id, color)
        }

        if (styled && spec.chipRes != 0) {
            val density = context.resources.displayMetrics.density
            v.setInt(R.id.w_title, "setBackgroundResource", spec.chipRes)
            v.setViewPadding(R.id.w_title, (10f * density).toInt(), (3f * density).toInt(), (10f * density).toInt(), (3f * density).toInt())
        } else {
            v.setInt(R.id.w_title, "setBackgroundResource", 0)
            v.setViewPadding(R.id.w_title, 0, 0, 0, 0)
        }

        val family = spec.family.takeIf { styled } ?: look.fontFamily
        text(v, R.id.w_chip, chip, family)
        text(v, R.id.w_title, title, family)
        text(v, R.id.w_caption, caption, family)

        if (active) {
            v.setViewVisibility(R.id.w_chrono, View.VISIBLE)
            v.setViewVisibility(R.id.w_idle, View.GONE)
            countdown(v, R.id.w_chrono, state.secondsLeft)
        } else {
            v.setViewVisibility(R.id.w_chrono, View.GONE)
            v.setViewVisibility(R.id.w_idle, View.VISIBLE)
            text(v, R.id.w_idle, if (state.phase == WidgetPhase.DONE) "✓" else "—", family)
        }

        val subText = subLineText(state, lang)
        val nextText = nextLineText(state, lang)

        if (size == 1 || size == 2) {
            text(v, R.id.w_sub, subText, family)
            val progress = (state.progress * 1000f).toInt()
            v.setProgressBar(R.id.w_progress, 1000, progress, false)
            v.setProgressBar(R.id.w_progress_dark, 1000, progress, false)
            v.setViewVisibility(R.id.w_progress, if (look.darkContent) View.GONE else View.VISIBLE)
            v.setViewVisibility(R.id.w_progress_dark, if (look.darkContent) View.VISIBLE else View.GONE)
        }

        if (size == 1) {
            text(
                v,
                R.id.w_next,
                nextText ?: tr(lang, "В ближайшие дни уроков нет", "No upcoming classes", "Жақын күндері сабақ жоқ", "Найближчими днями уроків немає"),
                family
            )
        }

        if (size == 2) {
            text(
                v,
                R.id.w_dayend,
                if (active && state.dayEnd != null) {
                    tr(lang, "Конец уроков ${state.dayEnd}", "Ends at ${state.dayEnd}", "Сабақ соңы ${state.dayEnd}", "Кінець уроків ${state.dayEnd}")
                } else "",
                family
            )
            text(
                v,
                R.id.w_next_label,
                if (state.phase == WidgetPhase.BEFORE) {
                    tr(lang, "Первый урок", "First class", "Бірінші сабақ", "Перший урок")
                } else {
                    tr(lang, "Следующий урок", "Next class", "Келесі сабақ", "Наступний урок")
                },
                family
            )
            val n = state.next
            if (n != null) {
                text(v, R.id.w_next_title, n.subject, family)
                val whenStr = when (state.nextDayOffset) {
                    0 -> tr(lang, "Сегодня, ${n.startTime}–${n.endTime}", "Today, ${n.startTime}–${n.endTime}", "Бүгін, ${n.startTime}–${n.endTime}", "Сьогодні, ${n.startTime}–${n.endTime}")
                    1 -> tr(lang, "Завтра, ${n.startTime}–${n.endTime}", "Tomorrow, ${n.startTime}–${n.endTime}", "Ертең, ${n.startTime}–${n.endTime}", "Завтра, ${n.startTime}–${n.endTime}")
                    else -> "${state.nextDayName}, ${n.startTime}–${n.endTime}"
                }
                text(v, R.id.w_next_when, whenStr, family)
            } else {
                text(v, R.id.w_next_title, tr(lang, "Уроков нет", "No classes", "Сабақ жоқ", "Уроків немає"), family)
                text(v, R.id.w_next_when, tr(lang, "В ближайшие дни", "Next few days", "Жақын күндері", "Найближчими днями"), family)
            }
            text(v, R.id.w_list, todayList(state.todayLessons, lang), family)
        }

        v.setOnClickPendingIntent(R.id.w_root, openApp(context))
        return v
    }

    fun buildWide(
        context: Context,
        m: WideModel,
        look: WidgetLook,
        dims: WidgetDims
    ): RemoteViews {
        val spec = StyleSpecs.of(look.style).recolored(look.customText)
        val v = RemoteViews(context.packageName, R.layout.widget_4x2_style)
        val density = context.resources.displayMetrics.density
        val fit = min(dims.heightDp / 150f, dims.widthDp / 320f).coerceIn(0.6f, 1f)
        val sc = look.textScale * fit
        val family = spec.family ?: look.fontFamily
        val timer = m.remainSeconds != null
        val secs = m.remainSeconds ?: 0L

        val rightKind = when (spec.right) {
            RightKind.NEXT -> if (m.hasNext) RightKind.NEXT else RightKind.NONE
            RightKind.REMAIN -> if (timer) RightKind.REMAIN else RightKind.NONE
            RightKind.REMAIN_LOW -> if (timer) RightKind.REMAIN_LOW else RightKind.NONE
            RightKind.NONE -> RightKind.NONE
        }

        v.setImageViewBitmap(
            R.id.w_bg,
            StyleArt.background(look.style, dims, look.alpha, rightKind, spec.bottomRow)
        )

        fun size(id: Int, sp: Float) {
            v.setTextViewTextSize(id, TypedValue.COMPLEX_UNIT_SP, sp * sc)
        }

        fun vis(on: Boolean): Int = if (on) View.VISIBLE else View.GONE

        size(R.id.w_date, 12f)
        v.setTextColor(R.id.w_date, spec.sub)
        text(v, R.id.w_date, m.date, family)

        val clocks = intArrayOf(R.id.w_clock, R.id.w_clock_mono, R.id.w_clock_serif)
        for (i in clocks.indices) {
            v.setViewVisibility(clocks[i], vis(i == spec.clockFace))
            size(clocks[i], 36f)
            v.setTextColor(clocks[i], spec.clock)
        }

        size(R.id.w_title, 15f)
        v.setTextColor(R.id.w_title, spec.title)
        text(v, R.id.w_title, m.title, family)
        v.setInt(R.id.w_title, "setBackgroundResource", spec.chipRes)
        val ph = if (spec.chipRes != 0) (10f * density).toInt() else 0
        val pv = if (spec.chipRes != 0) (2f * density).toInt() else 0
        v.setViewPadding(R.id.w_title, ph, pv, ph, pv)

        v.setViewVisibility(R.id.w_remain_row, vis(spec.leftRemain && timer))
        size(R.id.w_caption, 12f)
        v.setTextColor(R.id.w_caption, spec.sub)
        text(v, R.id.w_caption, m.remainLabel, family)
        countdown(v, R.id.w_chrono, secs)
        size(R.id.w_chrono, 14f)
        v.setTextColor(R.id.w_chrono, spec.text)

        v.setViewVisibility(R.id.w_bottom_row, vis(spec.bottomRow))
        v.setViewVisibility(R.id.w_bottom_remain, vis(spec.bottomRow && timer))
        size(R.id.w_b_caption, 12f)
        v.setTextColor(R.id.w_b_caption, spec.sub)
        text(v, R.id.w_b_caption, m.remainLabel, family)
        countdown(v, R.id.w_b_chrono, secs)
        size(R.id.w_b_chrono, 14f)
        v.setTextColor(R.id.w_b_chrono, spec.text)
        size(R.id.w_next_line, 12f)
        v.setTextColor(R.id.w_next_line, spec.text)
        text(
            v,
            R.id.w_next_line,
            if (m.hasNext) "${m.nextLabel} ${m.nextTitle} • ${m.nextWhen}" else "",
            family
        )

        v.setViewVisibility(R.id.w_next_card, vis(rightKind == RightKind.NEXT))
        size(R.id.w_next_label, 11f)
        v.setTextColor(R.id.w_next_label, spec.sub)
        text(v, R.id.w_next_label, m.nextLabel, family)
        size(R.id.w_next_title, 16f)
        v.setTextColor(R.id.w_next_title, spec.text)
        text(v, R.id.w_next_title, m.nextTitle, family)
        size(R.id.w_next_when, 15f)
        v.setTextColor(R.id.w_next_when, spec.text)
        text(v, R.id.w_next_when, if (m.nextWhen.isEmpty()) "" else "${m.nextWhen}  ›", family)

        v.setViewVisibility(R.id.w_remain_card, vis(rightKind == RightKind.REMAIN))
        size(R.id.w_rc_label, 11f)
        v.setTextColor(R.id.w_rc_label, spec.sub)
        text(v, R.id.w_rc_label, m.remainLabel.trimEnd(':'), family)
        countdown(v, R.id.w_rc_chrono, secs)
        size(R.id.w_rc_chrono, 22f)
        v.setTextColor(R.id.w_rc_chrono, spec.text)

        v.setViewVisibility(R.id.w_remain_low, vis(rightKind == RightKind.REMAIN_LOW))
        countdown(v, R.id.w_rl_chrono, secs)
        size(R.id.w_rl_chrono, 20f)
        v.setTextColor(R.id.w_rl_chrono, spec.text)

        v.setOnClickPendingIntent(R.id.w_root, openApp(context))
        return v
    }

    private fun tr(lang: String, ru: String, en: String, kk: String, uk: String): String = when (lang) {
        "en" -> en
        "kk" -> kk
        "uk" -> uk
        else -> ru
    }

    private fun subLineText(state: WClassState, lang: String): String {
        return when (state.phase) {
            WidgetPhase.BEFORE -> state.next?.let {
                tr(lang, "Начало в ${it.startTime}", "Starts at ${it.startTime}", "Басталуы ${it.startTime}", "Початок о ${it.startTime}")
            } ?: ""
            WidgetPhase.LESSON -> {
                val min = ((state.secondsLeft + 59L) / 60L).coerceAtLeast(1L)
                tr(lang, "До конца $min мин", "$min min left", "Соңына дейін $min мин", "До кінця $min хв")
            }
            WidgetPhase.BREAK, WidgetPhase.DONE, WidgetPhase.NO_LESSONS ->
                nextLineText(state, lang) ?: ""
        }
    }

    private fun nextLineText(state: WClassState, lang: String): String? {
        val n = state.next ?: return null
        return when (state.nextDayOffset) {
            0 -> {
                val min = ((state.secondsToNext + 59L) / 60L).coerceAtLeast(1L)
                tr(
                    lang,
                    "Следующий — ${n.subject} через $min мин",
                    "Next: ${n.subject} in $min min",
                    "Келесі — ${n.subject} $min мин кейін",
                    "Наступний — ${n.subject} через $min хв"
                )
            }
            1 -> tr(
                lang,
                "Следующий — ${n.subject} завтра в ${n.startTime}",
                "Next: ${n.subject} tomorrow at ${n.startTime}",
                "Келесі — ${n.subject} ертең ${n.startTime}-да",
                "Наступний — ${n.subject} завтра о ${n.startTime}"
            )
            else -> tr(
                lang,
                "Следующий — ${n.subject} (${state.nextDayName}) в ${n.startTime}",
                "Next: ${n.subject} (${state.nextDayName}) at ${n.startTime}",
                "Келесі — ${n.subject} (${state.nextDayName}) ${n.startTime}-да",
                "Наступний — ${n.subject} (${state.nextDayName}) о ${n.startTime}"
            )
        }
    }

    private fun countdown(v: RemoteViews, id: Int, secondsLeft: Long) {
        if (secondsLeft <= 0L) {
            v.setChronometerCountDown(id, true)
            v.setChronometer(id, SystemClock.elapsedRealtime(), null, false)
            return
        }
        v.setChronometerCountDown(id, true)
        v.setChronometer(id, SystemClock.elapsedRealtime() + secondsLeft * 1000L, null, true)
    }

    private fun openApp(context: Context): PendingIntent = PendingIntent.getActivity(
        context,
        0,
        Intent(context, MainActivity::class.java).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK),
        PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
    )

    private fun text(v: RemoteViews, id: Int, value: String, family: String?) {
        if (family == null || value.isEmpty()) {
            v.setTextViewText(id, value)
        } else {
            val span = SpannableString(value)
            span.setSpan(TypefaceSpan(family), 0, value.length, Spanned.SPAN_EXCLUSIVE_EXCLUSIVE)
            v.setTextViewText(id, span)
        }
    }

    private fun todayList(today: List<WLesson>, lang: String): String {
        if (today.isEmpty()) return tr(lang, "Сегодня уроков нет", "No classes today", "Бүгін сабақ жоқ", "Сьогодні уроків немає")
        val cal = Calendar.getInstance()
        val nowSec = cal.get(Calendar.HOUR_OF_DAY) * 3600 +
            cal.get(Calendar.MINUTE) * 60 +
            cal.get(Calendar.SECOND)
        return today.joinToString("\n") { s ->
            val current = nowSec in s.startSec until s.endSec
            val mark = if (current) "▸" else "  "
            "$mark ${s.number}. ${s.subject}  ${s.startTime}"
        }
    }
}
