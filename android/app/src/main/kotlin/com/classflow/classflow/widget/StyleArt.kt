package com.classflow.classflow.widget

import android.graphics.*
import kotlin.math.min

data class WidgetStyleSpec(
    val bgA: Int,
    val bgB: Int,
    val accent: Int,
    val textColor: Int,
    val mutedColor: Int,
    val borderColor: Int
)

object StyleArt {
    fun specFor(
        style: String,
        bgMode: String,
        alpha: Float,
        customTextColor: Int
    ): WidgetStyleSpec {
        val base = when (style) {
            "classic" -> when (bgMode) {
                "solid" -> WidgetStyleSpec(
                    0xFF141420.toInt(), 0xFF141420.toInt(), 0xFF9B6DFF.toInt(),
                    0xFFF4F4FA.toInt(), 0xFF9899AD.toInt(), 0x26FFFFFF
                )
                "glass" -> WidgetStyleSpec(
                    0x44FFFFFF, 0x3393C5FD, 0xFF7DD3FC.toInt(),
                    Color.WHITE, 0xCCFFFFFF.toInt(), 0x55FFFFFF
                )
                else -> WidgetStyleSpec(
                    0xFF141420.toInt(), 0xFF1E1B3A.toInt(), 0xFF9B6DFF.toInt(),
                    0xFFF4F4FA.toInt(), 0xFF9899AD.toInt(), 0x26FFFFFF
                )
            }
            "glass" -> WidgetStyleSpec(
                0x38FFFFFF, 0x2893C5FD, 0xFF7DD3FC.toInt(),
                Color.WHITE, 0xCCFFFFFF.toInt(), 0x55FFFFFF
            )
            "minimal" -> WidgetStyleSpec(
                0xFFFFFFFF.toInt(), 0xFFF1F5F9.toInt(), 0xFF4F46E5.toInt(),
                0xFF0F172A.toInt(), 0xFF64748B.toInt(), 0xFFE2E8F0.toInt()
            )
            "cyber" -> WidgetStyleSpec(
                0xFF031210.toInt(), 0xFF062924.toInt(), 0xFF00FF9C.toInt(),
                0xFFD8FFF2.toInt(), 0xFF6FB5A2.toInt(), 0x5500FF9C
            )
            "nature" -> WidgetStyleSpec(
                0xFF0E2317.toInt(), 0xFF1A422B.toInt(), 0xFF4ADE80.toInt(),
                0xFFEAF5EC.toInt(), 0xFF9BC2A8.toInt(), 0x444ADE80
            )
            "liquid" -> WidgetStyleSpec(
                0xFF0B1536.toInt(), 0xFF1E1B4B.toInt(), 0xFF38BDF8.toInt(),
                0xFFEFF6FF.toInt(), 0xFF93A5CE.toInt(), 0x5538BDF8
            )
            "darkFantasy" -> WidgetStyleSpec(
                0xFF160B18.toInt(), 0xFF2B1224.toInt(), 0xFFF43F5E.toInt(),
                0xFFFDF2F8.toInt(), 0xFFCBA6B7.toInt(), 0x55F43F5E
            )
            "retro" -> WidgetStyleSpec(
                0xFF1F1638.toInt(), 0xFF3A1C4A.toInt(), 0xFFFBBF24.toInt(),
                0xFFFFFBEB.toInt(), 0xFFFDE68A.toInt(), 0x66FBBF24
            )
            "elegant" -> WidgetStyleSpec(
                0xFF141416.toInt(), 0xFF23201C.toInt(), 0xFFD4AF37.toInt(),
                0xFFFAF7F0.toInt(), 0xFFB5ABA0.toInt(), 0x55D4AF37
            )
            "space" -> WidgetStyleSpec(
                0xFF050816.toInt(), 0xFF0F172A.toInt(), 0xFF818CF8.toInt(),
                0xFFF8FAFC.toInt(), 0xFF94A3B8.toInt(), 0x55818CF8
            )
            "newYear" -> WidgetStyleSpec(
                0xFF061511.toInt(), 0xFF102A21.toInt(), 0xFFFBBF24.toInt(),
                0xFFF8FAFC.toInt(), 0xFFA7C7BA.toInt(), 0x5510B981
            )
            else -> WidgetStyleSpec(
                0xFF0C051C.toInt(), 0xFF1F0942.toInt(), 0xFFFF2BD6.toInt(),
                0xFFFDF4FF.toInt(), 0xFFC4A7E7.toInt(), 0x55FF2BD6
            )
        }

        val tc = if (customTextColor != 0) customTextColor else base.textColor
        val mc = if (customTextColor != 0) {
            Color.argb(185, Color.red(tc), Color.green(tc), Color.blue(tc))
        } else {
            base.mutedColor
        }
        return base.copy(
            bgA = scaleAlpha(base.bgA, alpha),
            bgB = scaleAlpha(base.bgB, alpha),
            textColor = tc,
            mutedColor = mc
        )
    }

    private fun scaleAlpha(color: Int, factor: Float): Int {
        val a = (Color.alpha(color) * factor.coerceIn(0.2f, 1f)).toInt().coerceIn(30, 255)
        return Color.argb(a, Color.red(color), Color.green(color), Color.blue(color))
    }

    fun renderBackground(
        style: String,
        spec: WidgetStyleSpec,
        widthPx: Int,
        heightPx: Int,
        cornerRadiusPx: Float,
        density: Float
    ): Bitmap {
        val w = widthPx.coerceAtLeast(120)
        val h = heightPx.coerceAtLeast(60)
        val art = Bitmap.createBitmap(w, h, Bitmap.Config.ARGB_8888)
        val c = Canvas(art)
        val wf = w.toFloat()
        val hf = h.toFloat()

        // Calm, clean gradient background without diagonal bands
        val bgPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            shader = LinearGradient(0f, 0f, wf, hf, spec.bgA, spec.bgB, Shader.TileMode.CLAMP)
        }
        c.drawRect(0f, 0f, wf, hf, bgPaint)

        // Subtle soft radial glow where appropriate (no stripes or sharp artifacts)
        when (style) {
            "neon", "liquid", "darkFantasy" -> {
                drawGlowDisc(c, wf * 0.85f, hf * 0.25f, min(wf, hf) * 0.85f, spec.accent, 0.16f)
            }
            "glass" -> {
                drawGlowDisc(c, wf * 0.22f, hf * 0.22f, min(wf, hf) * 0.75f, Color.WHITE, 0.16f)
                drawGlowDisc(c, wf * 0.80f, hf * 0.80f, min(wf, hf) * 0.70f, 0xFF7DD3FC.toInt(), 0.14f)
            }
            "space" -> {
                val starPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply { color = 0x88FFFFFF.toInt() }
                val pts = floatArrayOf(0.14f, 0.22f, 0.44f, 0.15f, 0.78f, 0.24f, 0.88f, 0.68f, 0.60f, 0.82f)
                for (i in pts.indices step 2) {
                    c.drawCircle(wf * pts[i], hf * pts[i + 1], 1.6f * density, starPaint)
                }
            }
            "newYear" -> {
                drawGlowDisc(c, wf * 0.86f, hf * 0.20f, min(wf, hf) * 0.75f, 0xFF10B981.toInt(), 0.18f)
                drawGlowDisc(c, wf * 0.18f, hf * 0.85f, min(wf, hf) * 0.65f, 0xFFEF4444.toInt(), 0.12f)
                val snowPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply { color = 0x55FFFFFF }
                val pts = floatArrayOf(0.18f, 0.28f, 0.52f, 0.16f, 0.82f, 0.34f, 0.36f, 0.74f, 0.72f, 0.78f)
                for (i in pts.indices step 2) {
                    c.drawCircle(wf * pts[i], hf * pts[i + 1], 1.8f * density, snowPaint)
                }
            }
        }

        // Smooth rounded clipping + exact 1dp border
        val r = min(cornerRadiusPx, min(wf, hf) / 2f)
        val out = Bitmap.createBitmap(w, h, Bitmap.Config.ARGB_8888)
        val oc = Canvas(out)

        val clipPath = Path().apply {
            addRoundRect(RectF(0f, 0f, wf, hf), r, r, Path.Direction.CW)
        }
        oc.drawPath(clipPath, Paint(Paint.ANTI_ALIAS_FLAG))

        val xfer = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            xfermode = PorterDuffXfermode(PorterDuff.Mode.SRC_IN)
        }
        oc.drawBitmap(art, 0f, 0f, xfer)
        art.recycle()

        val sw = 1f * density
        val half = sw / 2f
        val borderPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            this.style = Paint.Style.STROKE
            strokeWidth = sw
            color = spec.borderColor
        }
        val borderRect = RectF(half, half, wf - half, hf - half)
        val br = (r - half).coerceAtLeast(1f)
        oc.drawRoundRect(borderRect, br, br, borderPaint)

        return out
    }

    private fun drawGlowDisc(c: Canvas, cx: Float, cy: Float, radius: Float, color: Int, alpha: Float) {
        val c0 = Color.argb((255 * alpha).toInt().coerceIn(0, 255), Color.red(color), Color.green(color), Color.blue(color))
        val c1 = Color.argb(0, Color.red(color), Color.green(color), Color.blue(color))
        val p = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            shader = RadialGradient(cx, cy, radius.coerceAtLeast(10f), c0, c1, Shader.TileMode.CLAMP)
        }
        c.drawCircle(cx, cy, radius, p)
    }
}
