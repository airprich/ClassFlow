package com.classflow.classflow.widget

import android.graphics.*
import kotlin.math.min
import kotlin.math.sin

data class WidgetStyleSpec(
    val bgA: Int,
    val bgB: Int,
    val accent: Int,
    val textColor: Int,
    val mutedColor: Int,
    val borderColor: Int,
    val glow: Boolean
)

object StyleArt {
    private const val TAU = 6.2831855f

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
                    0xFFF4F4FA.toInt(), 0xFF9899AD.toInt(), 0x22FFFFFF, false
                )
                "glass" -> WidgetStyleSpec(
                    0x44FFFFFF, 0x3393C5FD, 0xFF7DD3FC.toInt(),
                    Color.WHITE, 0xCCFFFFFF.toInt(), 0x55FFFFFF, false
                )
                else -> WidgetStyleSpec(
                    0xFF141420.toInt(), 0xFF1E1B3A.toInt(), 0xFF9B6DFF.toInt(),
                    0xFFF4F4FA.toInt(), 0xFF9899AD.toInt(), 0x26FFFFFF, false
                )
            }
            "glass" -> WidgetStyleSpec(
                0x38FFFFFF, 0x2893C5FD, 0xFF7DD3FC.toInt(),
                Color.WHITE, 0xCCFFFFFF.toInt(), 0x55FFFFFF, false
            )
            "minimal" -> WidgetStyleSpec(
                0xFFFFFFFF.toInt(), 0xFFF1F5F9.toInt(), 0xFF4F46E5.toInt(),
                0xFF0F172A.toInt(), 0xFF64748B.toInt(), 0xFFE2E8F0.toInt(), false
            )
            "cyber" -> WidgetStyleSpec(
                0xFF031210.toInt(), 0xFF062924.toInt(), 0xFF00FF9C.toInt(),
                0xFFD8FFF2.toInt(), 0xFF6FB5A2.toInt(), 0x8800FF9C.toInt(), true
            )
            "nature" -> WidgetStyleSpec(
                0xFF0E2317.toInt(), 0xFF1A422B.toInt(), 0xFF4ADE80.toInt(),
                0xFFEAF5EC.toInt(), 0xFF9BC2A8.toInt(), 0x554ADE80, false
            )
            "liquid" -> WidgetStyleSpec(
                0xFF0B1536.toInt(), 0xFF1E1B4B.toInt(), 0xFF38BDF8.toInt(),
                0xFFEFF6FF.toInt(), 0xFF93A5CE.toInt(), 0x6638BDF8, true
            )
            "darkFantasy" -> WidgetStyleSpec(
                0xFF160B18.toInt(), 0xFF2B1224.toInt(), 0xFFF43F5E.toInt(),
                0xFFFDF2F8.toInt(), 0xFFCBA6B7.toInt(), 0x66F43F5E, true
            )
            "retro" -> WidgetStyleSpec(
                0xFF1F1638.toInt(), 0xFF3A1C4A.toInt(), 0xFFFBBF24.toInt(),
                0xFFFFFBEB.toInt(), 0xFFFDE68A.toInt(), 0x88FBBF24.toInt(), false
            )
            "elegant" -> WidgetStyleSpec(
                0xFF141416.toInt(), 0xFF23201C.toInt(), 0xFFD4AF37.toInt(),
                0xFFFAF7F0.toInt(), 0xFFB5ABA0.toInt(), 0x66D4AF37, false
            )
            "space" -> WidgetStyleSpec(
                0xFF050816.toInt(), 0xFF0F172A.toInt(), 0xFF818CF8.toInt(),
                0xFFF8FAFC.toInt(), 0xFF94A3B8.toInt(), 0x66818CF8, true
            )
            else -> WidgetStyleSpec(
                0xFF0C051C.toInt(), 0xFF1F0942.toInt(), 0xFFFF2BD6.toInt(),
                0xFFFDF4FF.toInt(), 0xFFC4A7E7.toInt(), 0x88FF2BD6.toInt(), true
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
        val a = (Color.alpha(color) * factor.coerceIn(0.15f, 1f)).toInt().coerceIn(25, 255)
        return Color.argb(a, Color.red(color), Color.green(color), Color.blue(color))
    }

    fun renderBackground(
        style: String,
        spec: WidgetStyleSpec,
        widthPx: Int,
        heightPx: Int,
        cornerRadiusPx: Float
    ): Bitmap {
        val w = widthPx.coerceAtLeast(160)
        val h = heightPx.coerceAtLeast(80)
        val art = Bitmap.createBitmap(w, h, Bitmap.Config.ARGB_8888)
        val c = Canvas(art)
        val wf = w.toFloat()
        val hf = h.toFloat()

        // Base gradient
        val bgPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            shader = LinearGradient(0f, 0f, wf, hf, spec.bgA, spec.bgB, Shader.TileMode.CLAMP)
        }
        c.drawRect(0f, 0f, wf, hf, bgPaint)

        // Style-specific art accents
        when (style) {
            "neon", "liquid" -> {
                drawGlowDisc(c, wf * 0.84f, hf * 0.28f, hf * 0.75f, spec.accent, 0.26f)
                val wave = Path().apply {
                    moveTo(0f, hf * 0.80f)
                    var x = 0f
                    while (x <= wf) {
                        val t = x / wf
                        val y = hf * 0.76f + sin(t * TAU * 1.2f) * hf * 0.06f
                        lineTo(x, y)
                        x += 8f
                    }
                }
                val wp = Paint(Paint.ANTI_ALIAS_FLAG).apply {
                    this.style = Paint.Style.STROKE
                    strokeWidth = 3f
                    color = Color.argb(130, Color.red(spec.accent), Color.green(spec.accent), Color.blue(spec.accent))
                }
                c.drawPath(wave, wp)
            }
            "cyber" -> {
                val band = Path().apply {
                    moveTo(wf * 0.35f, 0f)
                    lineTo(wf * 0.62f, 0f)
                    lineTo(wf * 0.42f, hf)
                    lineTo(wf * 0.15f, hf)
                    close()
                }
                c.drawPath(band, Paint(Paint.ANTI_ALIAS_FLAG).apply { color = 0x33000000 })
            }
            "glass" -> {
                drawGlowDisc(c, wf * 0.2f, hf * 0.2f, hf * 0.65f, Color.WHITE, 0.22f)
                drawGlowDisc(c, wf * 0.82f, hf * 0.78f, hf * 0.60f, 0xFF7DD3FC.toInt(), 0.18f)
            }
            "space" -> {
                val starPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply { color = 0xAAFFFFFF.toInt() }
                val pts = floatArrayOf(0.15f, 0.22f, 0.42f, 0.14f, 0.78f, 0.25f, 0.88f, 0.65f, 0.62f, 0.82f)
                for (i in pts.indices step 2) {
                    c.drawCircle(wf * pts[i], hf * pts[i + 1], 2.2f, starPaint)
                }
            }
            "nature" -> {
                drawGlowDisc(c, wf * 0.88f, hf * 0.2f, hf * 0.70f, 0xFF4ADE80.toInt(), 0.16f)
            }
            "darkFantasy", "retro", "elegant" -> {
                drawGlowDisc(c, wf * 0.85f, hf * 0.25f, hf * 0.75f, spec.accent, 0.18f)
            }
        }

        // Border
        val r = min(cornerRadiusPx, min(wf, hf) / 2f)
        val borderPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            this.style = Paint.Style.STROKE
            strokeWidth = 2.4f
            color = spec.borderColor
        }

        // Mask into rounded rect (or cut corners for cyber)
        val out = Bitmap.createBitmap(w, h, Bitmap.Config.ARGB_8888)
        val oc = Canvas(out)
        val clipPath = if (style == "cyber") {
            cutPath(wf, hf, min(22f, r))
        } else {
            Path().apply { addRoundRect(RectF(0f, 0f, wf, hf), r, r, Path.Direction.CW) }
        }
        oc.drawPath(clipPath, Paint(Paint.ANTI_ALIAS_FLAG))
        val xfer = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            xfermode = PorterDuffXfermode(PorterDuff.Mode.SRC_IN)
        }
        oc.drawBitmap(art, 0f, 0f, xfer)
        art.recycle()

        val insetPath = if (style == "cyber") {
            cutPath(wf, hf, min(22f, r), 1.5f)
        } else {
            Path().apply {
                addRoundRect(RectF(1.5f, 1.5f, wf - 1.5f, hf - 1.5f), (r - 1.5f).coerceAtLeast(2f), (r - 1.5f).coerceAtLeast(2f), Path.Direction.CW)
            }
        }
        oc.drawPath(insetPath, borderPaint)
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

    private fun cutPath(w: Float, h: Float, cut: Float, ins: Float = 0f): Path {
        return Path().apply {
            moveTo(ins + cut, ins)
            lineTo(w - ins - cut, ins)
            lineTo(w - ins, ins + cut)
            lineTo(w - ins, h - ins - cut)
            lineTo(w - ins - cut, h - ins)
            lineTo(ins + cut, h - ins)
            lineTo(ins, h - ins - cut)
            lineTo(ins, ins + cut)
            close()
        }
    }
}
