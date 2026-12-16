package com.classflow.classflow.widget

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.res.ColorStateList
import android.os.Build
import android.os.SystemClock
import android.util.TypedValue
import android.view.View
import android.widget.RemoteViews
import com.classflow.classflow.MainActivity
import com.classflow.classflow.R

object WidgetUpdater {
    fun updateAll(context: Context) {
        val mgr = AppWidgetManager.getInstance(context)
        val status = WidgetEngine.computeStatus(context)
        val theme = WidgetEngine.loadTheme(context)
        val spec = StyleArt.specFor(theme.style, theme.bgMode, theme.alpha, theme.textColor)

        updateProvider(context, mgr, Widget2x2::class.java, R.layout.widget_2x2, "2x2", status, theme, spec)
        updateProvider(context, mgr, Widget4x2::class.java, R.layout.widget_4x2, "4x2", status, theme, spec)
        updateProvider(context, mgr, Widget4x4::class.java, R.layout.widget_4x4, "4x4", status, theme, spec)
        updateProvider(context, mgr, WidgetLock::class.java, R.layout.widget_lock, "lock", status, theme, spec)

        WidgetEngine.scheduleBoundaryUpdate(context, status.nextBoundaryMs)
    }

    private fun updateProvider(
        context: Context,
        mgr: AppWidgetManager,
        cls: Class<*>,
        layoutId: Int,
        kind: String,
        status: WStatus,
        theme: WThemeConfig,
        spec: WidgetStyleSpec
    ) {
        val ids = mgr.getAppWidgetIds(ComponentName(context, cls))
        if (ids.isEmpty()) return

        val density = context.resources.displayMetrics.density
        val cornerRadiusPx = context.resources.getDimension(R.dimen.widget_radius)

        val launchIntent = Intent(context, MainActivity::class.java)
        val pendingLaunch = PendingIntent.getActivity(
            context, 0, launchIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        val roomSuffix = if (theme.showRoom && status.room.isNotEmpty()) " · ${status.room}" else ""
        val isIdle = status.kind == "after" || status.kind == "weekend"
        val isBreak = status.kind == "break"

        val isEn = theme.language == "en"
        val accentOrBreak = if (isBreak) 0xFF10B981.toInt() else spec.accent
        val badgeText = when (status.kind) {
            "lesson" -> if (isEn) "IN CLASS" else "ИДЁТ УРОК"
            "break" -> if (isEn) "BREAK" else "ПЕРЕМЕНА"
            "before" -> if (isEn) "SOON" else "СКОРО УРОК"
            "weekend" -> if (isEn) "DAY OFF" else "ВЫХОДНОЙ"
            else -> if (isEn) "ALL DONE" else "ДЕНЬ ЗАВЕРШЁН"
        }

        for (id in ids) {
            val opts = mgr.getAppWidgetOptions(id)
            val minW = opts.getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_WIDTH, 0)
            val maxW = opts.getInt(AppWidgetManager.OPTION_APPWIDGET_MAX_WIDTH, 0)
            val minH = opts.getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_HEIGHT, 0)
            val maxH = opts.getInt(AppWidgetManager.OPTION_APPWIDGET_MAX_HEIGHT, 0)
            val (widthDp, heightDp) = if (minW > 0 && maxW > 0 && minH > 0 && maxH > 0) {
                ((minW + maxW) / 2f).coerceAtLeast(80f) to ((minH + maxH) / 2f).coerceAtLeast(48f)
            } else {
                when (kind) {
                    "2x2" -> 150f to 150f
                    "4x4" -> 320f to 320f
                    "lock" -> 160f to 70f
                    else -> 320f to 150f
                }
            }

            val bgBitmap = StyleArt.renderBackground(
                style = theme.style,
                spec = spec,
                widthPx = (widthDp * density).toInt(),
                heightPx = (heightDp * density).toInt(),
                cornerRadiusPx = cornerRadiusPx,
                density = density
            )

            val rv = RemoteViews(context.packageName, layoutId)
            rv.setOnClickPendingIntent(R.id.widget_root, pendingLaunch)
            rv.setImageViewBitmap(R.id.widget_bg, bgBitmap)

            val ts = theme.textScale

            if (kind != "lock") {
                rv.setTextViewText(R.id.widget_badge, badgeText)
                rv.setTextColor(R.id.widget_badge, accentOrBreak)
                rv.setTextViewTextSize(R.id.widget_badge, TypedValue.COMPLEX_UNIT_SP, 10.5f * ts)
            }

            val titleText = if (kind != "lock") {
                "${status.title}$roomSuffix"
            } else {
                status.title
            }
            val subText = if (kind == "lock") {
                "${status.subtitle}$roomSuffix"
            } else {
                status.subtitle
            }

            rv.setTextViewText(R.id.widget_title, titleText)
            rv.setTextColor(R.id.widget_title, spec.textColor)
            rv.setTextViewTextSize(
                R.id.widget_title,
                TypedValue.COMPLEX_UNIT_SP,
                (if (kind == "2x2") 15.5f else if (kind == "lock") 14.5f else 17f) * ts
            )

            rv.setTextViewText(R.id.widget_sub, subText)
            rv.setTextColor(R.id.widget_sub, spec.mutedColor)
            rv.setTextViewTextSize(
                R.id.widget_sub,
                TypedValue.COMPLEX_UNIT_SP,
                (if (kind == "2x2" || kind == "lock") 11.5f else 12f) * ts
            )

            if (kind != "lock") {
                if (theme.showProgress && !isIdle) {
                    rv.setViewVisibility(R.id.widget_progress, View.VISIBLE)
                    rv.setProgressBar(R.id.widget_progress, 100, status.progress, false)
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                        rv.setColorStateList(
                            R.id.widget_progress,
                            "setProgressTintList",
                            ColorStateList.valueOf(accentOrBreak)
                        )
                    }
                } else {
                    rv.setViewVisibility(R.id.widget_progress, View.GONE)
                }

                if (theme.showNext && status.nextLabel.isNotEmpty()) {
                    rv.setViewVisibility(R.id.widget_next, View.VISIBLE)
                    rv.setTextViewText(R.id.widget_next, status.nextLabel)
                    rv.setTextColor(R.id.widget_next, spec.mutedColor)
                    rv.setTextViewTextSize(R.id.widget_next, TypedValue.COMPLEX_UNIT_SP, 11.5f * ts)
                } else {
                    rv.setViewVisibility(R.id.widget_next, View.GONE)
                }
            }

            if (status.remainingMs > 0L) {
                rv.setViewVisibility(R.id.widget_timer, View.VISIBLE)
                rv.setViewVisibility(R.id.widget_idle_text, View.GONE)
                val target = SystemClock.elapsedRealtime() + status.remainingMs
                rv.setChronometer(R.id.widget_timer, target, null, true)
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
                    rv.setChronometerCountDown(R.id.widget_timer, true)
                }
                rv.setTextColor(
                    R.id.widget_timer,
                    if (kind == "lock" || isBreak) accentOrBreak else spec.textColor
                )
                rv.setTextViewTextSize(
                    R.id.widget_timer,
                    TypedValue.COMPLEX_UNIT_SP,
                    (if (kind == "2x2") 26f else if (kind == "lock") 21f else 24f) * ts
                )
            } else {
                rv.setViewVisibility(R.id.widget_timer, View.GONE)
                rv.setViewVisibility(R.id.widget_idle_text, View.VISIBLE)
                rv.setTextViewText(R.id.widget_idle_text, if (isEn) "Done" else "Готово")
                rv.setTextColor(R.id.widget_idle_text, accentOrBreak)
            }

            if (kind == "4x4") {
                rv.removeAllViews(R.id.widget_lessons_list)
                for (lesson in status.todayLessons) {
                    val row = RemoteViews(context.packageName, R.layout.widget_4x4_row)
                    row.setTextViewText(R.id.row_num, "${lesson.number}.")
                    row.setTextColor(R.id.row_num, accentOrBreak)
                    row.setTextViewTextSize(R.id.row_num, TypedValue.COMPLEX_UNIT_SP, 12f * ts)

                    val rowSubj = if (theme.showRoom && lesson.room.isNotEmpty()) {
                        "${lesson.subject} · ${lesson.room}"
                    } else {
                        lesson.subject
                    }
                    row.setTextViewText(R.id.row_subject, rowSubj)
                    row.setTextColor(R.id.row_subject, spec.textColor)
                    row.setTextViewTextSize(R.id.row_subject, TypedValue.COMPLEX_UNIT_SP, 12.5f * ts)

                    row.setTextViewText(R.id.row_time, "${lesson.startTime}–${lesson.endTime}")
                    row.setTextColor(R.id.row_time, spec.mutedColor)
                    row.setTextViewTextSize(R.id.row_time, TypedValue.COMPLEX_UNIT_SP, 11.5f * ts)

                    rv.addView(R.id.widget_lessons_list, row)
                }
            }

            mgr.updateAppWidget(id, rv)
        }
    }
}
