package com.classflow.classflow.widget

import org.json.JSONObject

data class WidgetLook(
    val lessonA: Int,
    val lessonB: Int,
    val breakA: Int,
    val breakB: Int,
    val beforeA: Int,
    val beforeB: Int,
    val idleA: Int,
    val idleB: Int,
    val bg: NativeWidgetBg,
    val glassBase: Int,
    val alpha: Int,
    val cornerDp: Int,
    val textColor: Int,
    val textScale: Float,
    val fontFamily: String?,
    val darkContent: Boolean,
    val style: NativeWidgetStyle,
    val customText: Int,
    val language: String
) {
    companion object {
        fun fromJson(raw: String?): WidgetLook {
            val obj = try {
                if (raw.isNullOrBlank()) JSONObject() else JSONObject(raw)
            } catch (_: Exception) {
                JSONObject()
            }

            val style = NativeWidgetStyle.fromId(obj.optString("widgetStyle", "neon"))
            val bg = NativeWidgetBg.fromId(obj.optString("widgetBg", "gradient"))
            val styled = style != NativeWidgetStyle.CLASSIC
            val glass = !styled && bg == NativeWidgetBg.GLASS

            val customText = obj.optInt("widgetTextColor", 0)
            val darkText = obj.optBoolean("widgetDarkText", false)
            val darkTheme = obj.optBoolean("appDark", true)
            val onBg = obj.optInt("appOnBg", if (darkTheme) 0xFFF2F4FF.toInt() else 0xFF14172B.toInt())

            val text = when {
                customText != 0 -> customText
                styled -> StyleSpecs.of(style).text
                glass -> onBg
                darkText -> 0xFF111827.toInt()
                else -> 0xFFFFFFFF.toInt()
            }

            val fontChoice = obj.optString("font", "sans").lowercase()
            val family = when (fontChoice) {
                "serif" -> "serif"
                "mono" -> "monospace"
                else -> null
            }

            val cornerDp = when (obj.optString("cardShape", "round").lowercase()) {
                "square" -> 6
                "soft" -> 14
                "pill" -> 36
                else -> 28
            }

            val alphaFloat = obj.optDouble("widgetAlpha", 1.0).toFloat().coerceIn(0.1f, 1f)
            val scaleFloat = obj.optDouble("widgetTextScale", 1.0).toFloat().coerceIn(0.7f, 1.4f)

            return WidgetLook(
                lessonA = obj.optInt("appLessonA", 0xFF7C5CFF.toInt()),
                lessonB = obj.optInt("appLessonB", 0xFF2E7BFF.toInt()),
                breakA = obj.optInt("appBreakA", 0xFF14B8A6.toInt()),
                breakB = obj.optInt("appBreakB", 0xFF22C55E.toInt()),
                beforeA = obj.optInt("appBeforeA", 0xFFF59E0B.toInt()),
                beforeB = obj.optInt("appBeforeB", 0xFFF97316.toInt()),
                idleA = obj.optInt("appIdleA", 0xFF3B4663.toInt()),
                idleB = obj.optInt("appIdleB", 0xFF1E2640.toInt()),
                bg = bg,
                glassBase = obj.optInt("appSurfaceSolid", 0xFF131A33.toInt()),
                alpha = (alphaFloat * 255f).toInt(),
                cornerDp = cornerDp,
                textColor = text,
                textScale = scaleFloat,
                fontFamily = family,
                darkContent = if (styled) false else if (glass) !darkTheme else darkText,
                style = style,
                customText = customText,
                language = obj.optString("appLanguage", "ru")
            )
        }
    }
}
