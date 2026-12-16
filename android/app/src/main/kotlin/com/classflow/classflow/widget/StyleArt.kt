package com.classflow.classflow.widget

import android.graphics.Bitmap
import android.graphics.BlurMaskFilter
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.LinearGradient
import android.graphics.Matrix
import android.graphics.Paint
import android.graphics.Path
import android.graphics.PorterDuff
import android.graphics.PorterDuffXfermode
import android.graphics.RadialGradient
import android.graphics.RectF
import android.graphics.Shader
import java.util.Random
import kotlin.math.floor
import kotlin.math.max
import kotlin.math.min
import kotlin.math.roundToInt
import kotlin.math.sin

enum class NativeWidgetStyle(val id: String) {
    CLASSIC("classic"),
    NEON("neon"),
    GLASS("glass"),
    MINIMAL("minimal"),
    CYBER("cyber"),
    NATURE("nature"),
    LIQUID("liquid"),
    DARK_FANTASY("darkFantasy"),
    RETRO("retro"),
    ELEGANT("elegant"),
    SPACE("space");

    companion object {
        fun fromId(raw: String?): NativeWidgetStyle {
            val norm = (raw ?: "").trim().lowercase()
            return when (norm) {
                "classic" -> CLASSIC
                "neon" -> NEON
                "glass" -> GLASS
                "minimal" -> MINIMAL
                "cyber" -> CYBER
                "nature" -> NATURE
                "liquid" -> LIQUID
                "darkfantasy", "dark_fantasy" -> DARK_FANTASY
                "retro" -> RETRO
                "elegant" -> ELEGANT
                "space" -> SPACE
                else -> NEON
            }
        }
    }
}

/** Какая карточка рисуется справа (её положение совпадает с макетом widget_4x2_style). */
enum class RightKind { NONE, NEXT, REMAIN, REMAIN_LOW }

/** Общая геометрия широкого макета: по этим долям фон рисует карточки, а макет раскладывает тексты. */
object WideGeo {
    const val PAD = 14f
    const val RIGHT_W = 0.40f
    const val BOTTOM_ROW = 42f
    const val REMAIN_TOP = 0.28f
    const val REMAIN_MID = 0.44f
    const val LOW_TOP = 0.58f
}

/** Рисует оформление виджета кодом: каждый из 10 стилей - свой набор форм, градиентов и свечения. */
object StyleArt {

    private const val MAX_SIDE_PX = 420f
    private const val TAU = 6.2831855f

    private class Ctx(val c: Canvas, val w: Float, val h: Float, val k: Float)

    private class CardLook(val fill: Int, val stroke: Int, val sw: Float, val rad: Float, val glow: Boolean)

    fun background(
        style: NativeWidgetStyle,
        dims: WidgetDims,
        alpha: Int,
        right: RightKind,
        bottomRow: Boolean
    ): Bitmap {
        val wd = dims.widthDp.coerceAtLeast(40f)
        val hd = dims.heightDp.coerceAtLeast(40f)
        val k = MAX_SIDE_PX / max(wd, hd)
        val bw = (wd * k).toInt().coerceAtLeast(2)
        val bh = (hd * k).toInt().coerceAtLeast(2)

        val art = Bitmap.createBitmap(bw, bh, Bitmap.Config.ARGB_8888)
        val g = Ctx(Canvas(art), bw.toFloat(), bh.toFloat(), k)

        when (style) {
            NativeWidgetStyle.NEON, NativeWidgetStyle.CLASSIC -> neon(g, bottomRow)
            NativeWidgetStyle.GLASS -> glass(g)
            NativeWidgetStyle.MINIMAL -> minimal(g)
            NativeWidgetStyle.CYBER -> cyber(g)
            NativeWidgetStyle.NATURE -> nature(g)
            NativeWidgetStyle.LIQUID -> liquid(g)
            NativeWidgetStyle.DARK_FANTASY -> darkFantasy(g)
            NativeWidgetStyle.RETRO -> retro(g, bottomRow)
            NativeWidgetStyle.ELEGANT -> elegant(g)
            NativeWidgetStyle.SPACE -> space(g)
        }
        if (right != RightKind.NONE) drawCard(g, style, cardRect(g, right))

        val out = Bitmap.createBitmap(bw, bh, Bitmap.Config.ARGB_8888)
        val oc = Canvas(out)
        oc.drawPath(maskPath(style, g), Paint(Paint.ANTI_ALIAS_FLAG))
        val mp = Paint(Paint.ANTI_ALIAS_FLAG)
        mp.xfermode = PorterDuffXfermode(PorterDuff.Mode.SRC_IN)
        mp.alpha = alpha.coerceIn(0, 255)
        oc.drawBitmap(art, 0f, 0f, mp)
        art.recycle()
        return out
    }

    private fun maskPath(style: NativeWidgetStyle, g: Ctx): Path = when (style) {
        NativeWidgetStyle.CYBER -> cutPath(0f, 0f, g.w, g.h, 16f * g.k)
        NativeWidgetStyle.RETRO -> notchPath(g.w, g.h, retroPx(g.h) * 2f)
        NativeWidgetStyle.MINIMAL, NativeWidgetStyle.NATURE, NativeWidgetStyle.DARK_FANTASY ->
            rrPath(0f, 0f, g.w, g.h, 24f * g.k)
        NativeWidgetStyle.SPACE -> rrPath(0f, 0f, g.w, g.h, 28f * g.k)
        else -> rrPath(0f, 0f, g.w, g.h, 26f * g.k)
    }

    private fun cardRect(g: Ctx, kind: RightKind): RectF {
        val pad = WideGeo.PAD * g.k
        val innerW = g.w - 2f * pad
        val innerH = g.h - 2f * pad
        val left = pad + innerW * (1f - WideGeo.RIGHT_W)
        val right = g.w - pad
        return when (kind) {
            RightKind.REMAIN -> RectF(
                left, pad + innerH * WideGeo.REMAIN_TOP,
                right, pad + innerH * (WideGeo.REMAIN_TOP + WideGeo.REMAIN_MID)
            )
            RightKind.REMAIN_LOW -> RectF(left, pad + innerH * WideGeo.LOW_TOP, right, pad + innerH)
            else -> RectF(left, pad, right, pad + innerH)
        }
    }

    private fun cardLook(style: NativeWidgetStyle): CardLook = when (style) {
        NativeWidgetStyle.GLASS -> CardLook(withA(0.20f, Color.WHITE), withA(0.45f, Color.WHITE), 1.2f, 20f, false)
        NativeWidgetStyle.MINIMAL -> CardLook(withA(0.08f, Color.WHITE), withA(0.14f, Color.WHITE), 1f, 16f, false)
        NativeWidgetStyle.CYBER -> CardLook(withA(0.40f, col("#0A2A48")), col("#27B5F2"), 1.4f, 14f, true)
        NativeWidgetStyle.NATURE -> CardLook(withA(0.42f, col("#0B1A12")), withA(0.30f, Color.WHITE), 1.1f, 16f, false)
        NativeWidgetStyle.LIQUID -> CardLook(withA(0.42f, col("#14104E")), withA(0.38f, col("#B9A8FF")), 1.2f, 20f, false)
        NativeWidgetStyle.DARK_FANTASY -> CardLook(withA(0.50f, col("#1A0E38")), withA(0.50f, col("#A78BFA")), 1.2f, 16f, false)
        NativeWidgetStyle.ELEGANT -> CardLook(withA(0.55f, col("#0A0805")), col("#C9972B"), 1.4f, 16f, true)
        NativeWidgetStyle.SPACE -> CardLook(withA(0.35f, col("#050A30")), col("#4A74FF"), 1.6f, 20f, true)
        else -> CardLook(withA(0.25f, Color.BLACK), withA(0.30f, Color.WHITE), 1f, 16f, false)
    }

    private fun drawCard(g: Ctx, style: NativeWidgetStyle, rect: RectF) {
        val look = cardLook(style)
        val ins = look.sw * g.k / 2f
        val r = RectF(rect.left + ins, rect.top + ins, rect.right - ins, rect.bottom - ins)
        val rad = min(look.rad * g.k, min(r.width(), r.height()) / 2f)
        g.c.drawRoundRect(r, rad, rad, fillPaint(look.fill))
        val path = Path()
        path.addRoundRect(r, rad, rad, Path.Direction.CW)
        if (look.glow) {
            glow(g.c, path, null, look.stroke, look.sw * g.k, 4f * g.k, 0.55f)
        } else {
            g.c.drawPath(path, strokePaint(look.stroke, look.sw * g.k))
        }
    }

    // 1. Neon
    private fun neon(g: Ctx, bottomRow: Boolean) {
        val c = g.c; val w = g.w; val h = g.h; val k = g.k
        c.drawRect(0f, 0f, w, h, shaderPaint(lin(0f, 0f, w, h, col("#1E0B4B"), col("#0B0B30"))))
        glowDisc(g, w * 0.82f, h * 0.35f, h * 1.0f, col("#7A3DFF"), 0.40f)
        glowDisc(g, w * 0.05f, h * 1.0f, h * 0.9f, col("#FF3FC8"), 0.30f)

        val wave = Path()
        wave.moveTo(0f, h * 0.80f)
        var px = 0f
        while (px <= w) {
            val t = px / w
            val y = h * 0.74f + sin(t * TAU * 1.3f + 0.6f) * h * 0.07f - t * h * 0.08f
            wave.lineTo(px, y)
            px += 5f
        }
        glow(c, wave, lin(0f, 0f, w, 0f, col("#FF4FD8"), col("#7A5CFF"), col("#2FD0FF")), 0, 2.2f * k, 6f * k, 0.7f)

        atom(c, w * 0.80f, h * 0.36f, h * 0.24f, k)

        if (bottomRow) {
            val top = h - WideGeo.BOTTOM_ROW * k
            c.drawRect(0f, top, w, h, fillPaint(withA(0.34f, col("#0A0420"))))
            c.drawRect(0f, top, w, top + 1.2f * k, fillPaint(withA(0.45f, col("#8A5CFF"))))
        }

        val ins = 1.8f * k
        val border = rrPath(ins, ins, w - ins, h - ins, 26f * k - ins)
        glow(c, border, lin(0f, 0f, w, h, col("#FF4FD8"), col("#7A5CFF"), col("#2FB8FF")), 0, 3f * k, 6f * k, 0.75f)
    }

    private fun atom(c: Canvas, cx: Float, cy: Float, r: Float, k: Float) {
        val sh = lin(cx - r, cy - r, cx + r, cy + r, col("#8FF1FF"), col("#B58CFF"))
        for (ang in intArrayOf(0, 60, 120)) {
            val p = Path()
            p.addOval(RectF(cx - r, cy - r * 0.36f, cx + r, cy + r * 0.36f), Path.Direction.CW)
            val m = Matrix()
            m.setRotate(ang.toFloat(), cx, cy)
            p.transform(m)
            glow(c, p, sh, 0, 1.6f * k, 4f * k, 0.6f)
        }
        c.drawCircle(cx, cy, r * 0.30f, shaderPaint(rad(cx, cy, r * 0.30f, withA(0.55f, col("#B58CFF")), withA(0f, col("#B58CFF")))))
        c.drawCircle(cx, cy, r * 0.15f, shaderPaint(rad(cx, cy, r * 0.15f, Color.WHITE, col("#8A5CFF"))))
    }

    // 2. Glass
    private fun glass(g: Ctx) {
        val c = g.c; val w = g.w; val h = g.h; val k = g.k
        c.drawRect(0f, 0f, w, h, shaderPaint(lin(0f, 0f, w, h, col("#8E7DAB"), col("#B79FC8"), col("#6D5A8C"))))
        glowDisc(g, w * 0.25f, h * 0.25f, h * 0.75f, Color.WHITE, 0.26f)
        glowDisc(g, w * 0.60f, h * 0.90f, h * 0.85f, col("#F3D5FF"), 0.24f)
        glowDisc(g, w * 0.92f, h * 0.60f, h * 0.70f, Color.WHITE, 0.18f)
        c.drawRect(
            0f, 0f, w * 0.70f, h,
            shaderPaint(lin(0f, 0f, w * 0.70f, 0f, withA(0.32f, col("#241040")), withA(0f, col("#241040"))))
        )

        val cx = w * 0.80f; val cy = h * 0.26f; val r = h * 0.30f
        c.drawCircle(cx, cy, r, shaderPaint(rad(cx - r * 0.3f, cy - r * 0.3f, r * 1.3f, withA(0.50f, Color.WHITE), withA(0.10f, col("#8A7CFF")))))
        c.drawCircle(cx, cy, r, strokePaint(withA(0.55f, Color.WHITE), 1.4f * k))
        val cx2 = w * 0.745f; val cy2 = h * 0.42f; val r2 = h * 0.12f
        c.drawCircle(cx2, cy2, r2, shaderPaint(rad(cx2 - r2 * 0.3f, cy2 - r2 * 0.3f, r2 * 1.3f, withA(0.55f, Color.WHITE), withA(0.12f, col("#8A7CFF")))))
        c.drawCircle(cx2, cy2, r2, strokePaint(withA(0.5f, Color.WHITE), 1.2f * k))

        c.drawRect(0f, 0f, w, h * 0.6f, shaderPaint(lin(0f, 0f, 0f, h * 0.6f, withA(0.26f, Color.WHITE), withA(0f, Color.WHITE))))
        val ins = 1f * k
        c.drawPath(rrPath(ins, ins, w - ins, h - ins, 26f * k - ins), strokePaint(withA(0.50f, Color.WHITE), 1.6f * k))
    }

    // 3. Minimal
    private fun minimal(g: Ctx) {
        val c = g.c; val w = g.w; val h = g.h; val k = g.k
        c.drawRect(0f, 0f, w, h, shaderPaint(lin(0f, 0f, 0f, h, col("#16161C"), col("#0A0A0E"))))
        val ins = 0.8f * k
        c.drawPath(rrPath(ins, ins, w - ins, h - ins, 24f * k - ins), strokePaint(withA(0.12f, Color.WHITE), 1.2f * k))

        val dx = w * 0.62f
        c.drawLine(dx, h * 0.16f, dx, h * 0.84f, strokePaint(withA(0.10f, Color.WHITE), 1f * k))

        val cx = w - 28f * k; val cy = h * 0.23f; val s = 8.5f * k
        val ic = withA(0.85f, col("#C4B5FD"))
        val box = RectF(cx - s, cy - s * 0.9f, cx + s, cy + s)
        c.drawRoundRect(box, 2.6f * k, 2.6f * k, strokePaint(ic, 1.4f * k))
        c.drawLine(box.left, cy - s * 0.35f, box.right, cy - s * 0.35f, strokePaint(ic, 1.2f * k))
        c.drawLine(cx - s * 0.5f, box.top - 2f * k, cx - s * 0.5f, box.top + 2f * k, strokePaint(ic, 1.4f * k))
        c.drawLine(cx + s * 0.5f, box.top - 2f * k, cx + s * 0.5f, box.top + 2f * k, strokePaint(ic, 1.4f * k))
        for (i in 0..2) {
            for (j in 0..1) {
                c.drawCircle(cx - s * 0.55f + i * s * 0.55f, cy + s * 0.05f + j * s * 0.5f, 0.95f * k, fillPaint(ic))
            }
        }
    }

    // 4. Cyber
    private fun cyber(g: Ctx) {
        val c = g.c; val w = g.w; val h = g.h; val k = g.k
        c.drawRect(0f, 0f, w, h, shaderPaint(lin(0f, 0f, w, h, col("#07131F"), col("#091B30"))))
        val band = Path()
        band.moveTo(w * 0.30f, 0f); band.lineTo(w * 0.62f, 0f); band.lineTo(w * 0.40f, h); band.lineTo(w * 0.08f, h); band.close()
        c.drawPath(band, fillPaint(withA(0.45f, col("#02060D"))))
        glowDisc(g, w * 0.92f, h * 0.5f, h * 0.9f, col("#0AA7FF"), 0.20f)

        val cut = 16f * k; val ins = 1.5f * k
        glow(c, cutPath(ins, ins, w - ins, h - ins, cut), null, col("#1FC2FF"), 2.4f * k, 5f * k, 0.6f)

        val accent = col("#1FC2FF")
        c.drawRect(w * 0.07f, 0f, w * 0.25f, 3.2f * k, fillPaint(accent))
        for (i in 0..2) {
            val x0 = w * 0.78f + i * 11f * k
            val s = Path()
            s.moveTo(x0 + 5f * k, 0f); s.lineTo(x0 + 13f * k, 0f); s.lineTo(x0 + 8f * k, 7f * k); s.lineTo(x0, 7f * k); s.close()
            c.drawPath(s, fillPaint(withA(0.95f, accent)))
        }
        val thick = strokePaint(accent, 4.5f * k, Paint.Cap.BUTT)
        c.drawLine(cut, h - 2.3f * k, w * 0.30f, h - 2.3f * k, thick)
        c.drawLine(2.3f * k, h - cut, 2.3f * k, h * 0.64f, thick)
        c.drawLine(w * 0.70f, h - 2.3f * k, w - cut, h - 2.3f * k, thick)
        c.drawLine(w - 2.3f * k, h - cut, w - 2.3f * k, h * 0.64f, thick)
    }

    // 5. Nature
    private fun nature(g: Ctx) {
        val c = g.c; val w = g.w; val h = g.h; val k = g.k
        c.drawRect(0f, 0f, w, h, shaderPaint(lin(0f, 0f, 0f, h * 0.75f, col("#86A6C0"), col("#E4EDEE"))))

        val m = Path()
        m.moveTo(0f, h * 0.72f); m.lineTo(w * 0.16f, h * 0.46f); m.lineTo(w * 0.28f, h * 0.54f)
        m.lineTo(w * 0.46f, h * 0.14f); m.lineTo(w * 0.58f, h * 0.40f); m.lineTo(w * 0.68f, h * 0.30f)
        m.lineTo(w * 0.86f, h * 0.56f); m.lineTo(w, h * 0.48f); m.lineTo(w, h); m.lineTo(0f, h); m.close()
        c.drawPath(m, shaderPaint(lin(0f, h * 0.1f, 0f, h * 0.9f, col("#8DA2B4"), col("#4A6572"))))

        val snow = Path()
        snow.moveTo(w * 0.46f, h * 0.14f); snow.lineTo(w * 0.505f, h * 0.30f); snow.lineTo(w * 0.48f, h * 0.27f)
        snow.lineTo(w * 0.46f, h * 0.33f); snow.lineTo(w * 0.435f, h * 0.27f); snow.lineTo(w * 0.41f, h * 0.30f); snow.close()
        c.drawPath(snow, fillPaint(withA(0.93f, Color.WHITE)))
        val snow2 = Path()
        snow2.moveTo(w * 0.68f, h * 0.30f); snow2.lineTo(w * 0.705f, h * 0.38f)
        snow2.lineTo(w * 0.68f, h * 0.36f); snow2.lineTo(w * 0.655f, h * 0.38f); snow2.close()
        c.drawPath(snow2, fillPaint(withA(0.9f, Color.WHITE)))

        val hills = Path()
        hills.moveTo(0f, h)
        var px = 0f
        while (px <= w + 4f) {
            val t = px / w
            hills.lineTo(px, h * 0.68f + sin(t * TAU * 1.5f + 0.4f) * h * 0.04f)
            px += 4f
        }
        hills.lineTo(w, h); hills.close()
        c.drawPath(hills, shaderPaint(lin(0f, h * 0.6f, 0f, h, col("#3F6B4F"), col("#17331F"))))
        c.drawRect(0f, h * 0.84f, w, h, shaderPaint(lin(0f, h * 0.84f, 0f, h, col("#1B3A25"), col("#0B1C12"))))

        val pineDark = col("#0F2A1A"); val pineLight = col("#183B26")
        pine(c, w * 0.70f, h * 0.98f, h * 0.55f, pineLight)
        pine(c, w * 0.78f, h * 1.00f, h * 0.80f, pineDark)
        pine(c, w * 0.86f, h * 0.98f, h * 0.62f, pineLight)
        pine(c, w * 0.93f, h * 1.00f, h * 0.88f, pineDark)
        pine(c, w * 0.99f, h * 0.98f, h * 0.60f, pineLight)
        pine(c, w * 0.04f, h * 1.00f, h * 0.55f, pineDark)
        pine(c, w * 0.11f, h * 0.99f, h * 0.42f, pineLight)

        c.drawRect(0f, 0f, w, h, shaderPaint(lin(0f, 0f, w * 0.66f, 0f, withA(0.58f, Color.BLACK), withA(0f, Color.BLACK))))
        c.drawRect(0f, h * 0.5f, w, h, shaderPaint(lin(0f, h * 0.5f, 0f, h, withA(0f, Color.BLACK), withA(0.40f, Color.BLACK))))
        val ins = 0.8f * k
        c.drawPath(rrPath(ins, ins, w - ins, h - ins, 24f * k - ins), strokePaint(withA(0.28f, Color.WHITE), 1.2f * k))
    }

    private fun pine(c: Canvas, x: Float, baseY: Float, hgt: Float, color: Int) {
        val p = fillPaint(color)
        val width = hgt * 0.46f
        val layers = 4
        for (i in 0 until layers) {
            val top = baseY - hgt + hgt * 0.68f * (i / layers.toFloat())
            val lh = hgt * 0.42f
            val lw = width * (0.45f + 0.55f * (i + 1) / layers)
            val t = Path()
            t.moveTo(x, top); t.lineTo(x + lw / 2f, top + lh); t.lineTo(x - lw / 2f, top + lh); t.close()
            c.drawPath(t, p)
        }
        c.drawRect(x - width * 0.05f, baseY - hgt * 0.12f, x + width * 0.05f, baseY, p)
    }

    // 6. Liquid
    private fun liquid(g: Ctx) {
        val c = g.c; val w = g.w; val h = g.h; val k = g.k
        c.drawRect(0f, 0f, w, h, shaderPaint(lin(0f, 0f, w, h, col("#5A1FD8"), col("#2A4BE6"))))
        val pcx = w * 0.90f; val pcy = h * 0.14f; val pr = h * 0.34f
        c.drawCircle(pcx, pcy, pr, shaderPaint(rad(pcx - pr * 0.3f, pcy - pr * 0.3f, pr * 1.3f, withA(0.85f, col("#3A2BC0")), withA(0.95f, col("#120E50")))))

        waveFill(g, h * 0.24f, h * 0.08f, 1.0f, 1.0f, true,
            lin(0f, 0f, w, 0f, withA(0.55f, col("#FF7AE0")), withA(0.18f, col("#7A5CFF"))))
        waveFill(g, h * 0.62f, h * 0.10f, 1.2f, 0.5f, false,
            lin(0f, 0f, w, 0f, withA(0.88f, col("#FF3FC8")), withA(0.50f, col("#8B3DFF"))))
        waveFill(g, h * 0.78f, h * 0.07f, 1.6f, 2.2f, false,
            lin(0f, 0f, w, 0f, withA(0.80f, col("#2FA8FF")), withA(0.65f, col("#5B3DFF"))))

        val hl = Path()
        var px = 0f
        hl.moveTo(0f, h * 0.62f)
        while (px <= w) {
            val t = px / w
            hl.lineTo(px, h * 0.62f + sin(t * TAU * 1.2f + 0.5f) * h * 0.10f)
            px += 4f
        }
        c.drawPath(hl, strokePaint(withA(0.30f, Color.WHITE), 1.4f * k))

        val ins = 1f * k
        c.drawPath(rrPath(ins, ins, w - ins, h - ins, 26f * k - ins), strokePaint(withA(0.38f, Color.WHITE), 1.6f * k))
    }

    private fun waveFill(g: Ctx, yBase: Float, amp: Float, freq: Float, phase: Float, up: Boolean, sh: Shader) {
        val edge = if (up) 0f else g.h
        val p = Path()
        p.moveTo(0f, edge)
        var px = 0f
        while (px <= g.w + 4f) {
            val t = px / g.w
            p.lineTo(px, yBase + sin(t * TAU * freq + phase) * amp)
            px += 4f
        }
        p.lineTo(g.w, edge); p.close()
        g.c.drawPath(p, shaderPaint(sh))
    }

    // 7. Dark Fantasy
    private fun darkFantasy(g: Ctx) {
        val c = g.c; val w = g.w; val h = g.h; val k = g.k
        c.drawRect(0f, 0f, w, h, shaderPaint(lin(0f, 0f, 0f, h, col("#120C2A"), col("#2B1454"))))
        val rnd = Random(7)
        for (i in 0 until 22) {
            val sx = rnd.nextFloat() * w; val sy = rnd.nextFloat() * h * 0.6f
            c.drawCircle(sx, sy, (0.5f + rnd.nextFloat() * 0.9f) * k, fillPaint(withA(0.35f + rnd.nextFloat() * 0.5f, Color.WHITE)))
        }

        val mx = w * 0.56f; val my = h * 0.28f; val mr = h * 0.22f
        glowDisc(g, mx, my, mr * 2.4f, col("#9A7BFF"), 0.38f)
        c.drawCircle(mx, my, mr, shaderPaint(rad(mx - mr * 0.3f, my - mr * 0.3f, mr * 1.5f, col("#EFE6FF"), col("#8A6FD0"))))
        c.drawCircle(mx - mr * 0.30f, my + mr * 0.20f, mr * 0.20f, fillPaint(withA(0.18f, col("#4B2C8A"))))
        c.drawCircle(mx + mr * 0.35f, my - mr * 0.25f, mr * 0.14f, fillPaint(withA(0.16f, col("#4B2C8A"))))
        c.drawCircle(mx + mr * 0.10f, my + mr * 0.50f, mr * 0.10f, fillPaint(withA(0.14f, col("#4B2C8A"))))

        val sil = fillPaint(col("#0B0716"))
        c.drawRect(w * 0.64f, h * 0.60f, w * 0.80f, h, sil)
        val towers = arrayOf(
            floatArrayOf(0.62f, 0.665f, 0.42f),
            floatArrayOf(0.69f, 0.725f, 0.30f),
            floatArrayOf(0.745f, 0.80f, 0.46f)
        )
        for (t in towers) {
            val x0 = w * t[0]; val x1 = w * t[1]; val top = h * t[2]
            c.drawRect(x0, top, x1, h, sil)
            val roof = Path()
            roof.moveTo(x0 - 1.5f * k, top); roof.lineTo(x1 + 1.5f * k, top); roof.lineTo((x0 + x1) / 2f, top - (x1 - x0) * 1.5f); roof.close()
            c.drawPath(roof, sil)
        }
        val win = fillPaint(withA(0.9f, col("#FFD27A")))
        c.drawRect(w * 0.700f, h * 0.42f, w * 0.710f, h * 0.48f, win)
        c.drawRect(w * 0.760f, h * 0.60f, w * 0.770f, h * 0.66f, win)
        c.drawRect(w * 0.665f, h * 0.70f, w * 0.675f, h * 0.76f, win)

        val forest = col("#0A0614")
        val xs = floatArrayOf(0.03f, 0.09f, 0.16f, 0.23f, 0.31f, 0.40f, 0.47f)
        val hs = floatArrayOf(0.62f, 0.50f, 0.72f, 0.46f, 0.60f, 0.42f, 0.52f)
        for (i in xs.indices) pine(c, w * xs[i], h * 1.02f, h * hs[i], forest)
        c.drawRect(0f, h * 0.93f, w, h, shaderPaint(lin(0f, h * 0.93f, 0f, h, withA(0f, col("#0A0614")), col("#0A0614"))))

        val ins = 0.8f * k
        c.drawPath(rrPath(ins, ins, w - ins, h - ins, 24f * k - ins), strokePaint(withA(0.50f, col("#A78BFA")), 1.4f * k))
    }

    // 8. Retro
    private val CAT = arrayOf(
        "..DD........DD..",
        ".DOOD......DOOD.",
        ".DOOODDDDDDOOOD.",
        "DOOOOOOOOOOOOOOD",
        "DOOOSOOSSOOSOOOD",
        "DOOOOOOOOOOOOOOD",
        "DOEEOOOOOOOOEEOD",
        "DOEEOOOOOOOOEEOD",
        "DOOOOOOPPOOOOOOD",
        "DOOWWWWOOWWWWOOD",
        ".DOOWWWWWWWWOOD.",
        "..DOOOOOOOOOOD..",
        "..DOWWOOOOWWOD..",
        "..DDDDDDDDDDDD.."
    )

    private val CLOUD = arrayOf(
        "....LLLL....",
        "..LLLLLLLL..",
        ".XXXXXXXXXX.",
        "XXXXXXXXXXXX",
        ".XXXXXXXXXX."
    )

    private val HEART = arrayOf(
        ".XX.XX.",
        "XXXXXXX",
        "XXXXXXX",
        ".XXXXX.",
        "..XXX..",
        "...X..."
    )

    private fun retroPx(h: Float): Float = max(2f, floor(h / 38f))

    private fun retro(g: Ctx, bottomRow: Boolean) {
        val c = g.c; val w = g.w; val h = g.h; val k = g.k
        val p = retroPx(h)

        val bandH = p * 3f
        val bands = max(1f, h / bandH)
        var y = 0f; var i = 0
        while (y < h) {
            val t = (i / bands).coerceIn(0f, 1f)
            c.drawRect(0f, y, w, y + bandH, flat(mix(col("#0C2260"), col("#070E2C"), t)))
            y += bandH; i++
        }

        val rnd = Random(11)
        for (s in 0 until 14) {
            val sx = floor(rnd.nextFloat() * w / p) * p
            val sy = floor(rnd.nextFloat() * h * 0.5f / p) * p
            c.drawRect(sx, sy, sx + p, sy + p, flat(withA(0.8f, Color.WHITE)))
        }

        val pal = mapOf(
            'D' to col("#3A2412"), 'O' to col("#E39A3D"), 'S' to col("#B86F22"),
            'W' to col("#F8E6B8"), 'E' to col("#1B1B1B"), 'P' to col("#F28B9B"),
            'L' to col("#8FC3FF"), 'X' to col("#3F86F0")
        )
        sprite(c, CLOUD, snap(w * 0.42f, p), snap(h * 0.10f, p), p, pal)
        sprite(c, CLOUD, snap(w * 0.60f, p), snap(h * 0.34f, p), p, pal)

        val groundTop = if (bottomRow) h - WideGeo.BOTTOM_ROW * k else h - p * 4f
        c.drawRect(0f, groundTop, w, h, flat(col("#150C2B")))
        c.drawRect(0f, groundTop, w, groundTop + p, flat(col("#D2453B")))

        val cs = max(2f, floor(min(h * 0.46f / 14f, w * 0.30f / 16f)))
        val catX = snap(w - 16f * cs - 12f * k, cs)
        val catY = max(0f, groundTop - 14f * cs)
        sprite(c, CAT, catX, snap(catY, cs), cs, pal)

        val hc = max(2f, floor(p * 0.8f))
        val heartPal = mapOf('X' to col("#FF3B4E"))
        for (n in 0..2) {
            val hx = w - 12f * k - (3 - n) * (9f * hc)
            sprite(c, HEART, snap(hx, hc), snap(9f * k, hc), hc, heartPal)
        }

        val bc = flat(col("#38C8FF"))
        c.drawRect(0f, 0f, w, p, bc); c.drawRect(0f, h - p, w, h, bc)
        c.drawRect(0f, 0f, p, h, bc); c.drawRect(w - p, 0f, w, h, bc)
        val dash = flat(withA(0.9f, Color.WHITE))
        var dx = p * 4f
        while (dx < w - p * 6f) {
            c.drawRect(dx, 0f, dx + p * 2f, p, dash)
            c.drawRect(dx, h - p, dx + p * 2f, h, dash)
            dx += p * 8f
        }
    }

    private fun sprite(c: Canvas, rows: Array<String>, x: Float, y: Float, cs: Float, pal: Map<Char, Int>) {
        val paint = Paint()
        for (j in rows.indices) {
            val row = rows[j]
            for (i in row.indices) {
                val color = pal[row[i]]
                if (color != null) {
                    paint.color = color
                    c.drawRect(x + i * cs, y + j * cs, x + (i + 1) * cs, y + (j + 1) * cs, paint)
                }
            }
        }
    }

    private fun snap(v: Float, unit: Float): Float = floor(v / unit) * unit

    // 9. Elegant
    private fun elegant(g: Ctx) {
        val c = g.c; val w = g.w; val h = g.h; val k = g.k
        c.drawRect(0f, 0f, w, h, shaderPaint(lin(0f, 0f, w, h, col("#0C0A07"), col("#1C1508"), col("#0A0805"))))
        glowDisc(g, w * 0.78f, h * 0.30f, h * 1.0f, col("#C9972B"), 0.30f)

        val gold = lin(0f, h, w, 0f, col("#6B4A12"), col("#F6D77A"), col("#B8801F"))
        val offs = floatArrayOf(0f, 0.04f, 0.08f)
        for (i in offs.indices) {
            val off = offs[i]
            val p = Path()
            p.moveTo(w * (0.30f + off), h * 1.05f)
            p.cubicTo(w * (0.50f + off), h * 0.85f, w * (0.62f + off), h * 0.05f, w * 1.02f, h * (0.10f + off * 0.6f))
            glow(c, p, gold, 0, (3.4f - i * 1.0f) * k, 5f * k, 0.5f)
        }

        val cx = w * 0.56f; val cy = h * 0.13f; val cw = 24f * k; val ch = 15f * k
        val crown = Path()
        crown.moveTo(cx - cw / 2f, cy + ch); crown.lineTo(cx - cw / 2f, cy + ch * 0.30f)
        crown.lineTo(cx - cw * 0.25f, cy + ch * 0.62f); crown.lineTo(cx, cy)
        crown.lineTo(cx + cw * 0.25f, cy + ch * 0.62f); crown.lineTo(cx + cw / 2f, cy + ch * 0.30f)
        crown.lineTo(cx + cw / 2f, cy + ch); crown.close()
        c.drawPath(crown, shaderPaint(lin(cx - cw / 2f, cy, cx + cw / 2f, cy + ch, col("#F9E39A"), col("#B8801F"))))
        val dot = fillPaint(col("#F9E39A"))
        c.drawCircle(cx - cw / 2f, cy + ch * 0.30f - 1.2f * k, 1.7f * k, dot)
        c.drawCircle(cx, cy - 1.2f * k, 1.9f * k, dot)
        c.drawCircle(cx + cw / 2f, cy + ch * 0.30f - 1.2f * k, 1.7f * k, dot)

        val ins = 1.4f * k
        glow(c, rrPath(ins, ins, w - ins, h - ins, 26f * k - ins),
            lin(0f, 0f, w, h, col("#F6D77A"), col("#A87A1D"), col("#F6D77A")), 0, 2f * k, 4f * k, 0.55f)
    }

    // 10. Space
    private fun space(g: Ctx) {
        val c = g.c; val w = g.w; val h = g.h; val k = g.k
        c.drawRect(0f, 0f, w, h, shaderPaint(lin(0f, 0f, w, h, col("#0A0A33"), col("#1B0F55"), col("#0A1448"))))
        glowDisc(g, w * 0.20f, h * 0.95f, h * 0.95f, col("#5B2BFF"), 0.38f)
        glowDisc(g, w * 0.88f, h * 0.20f, h * 0.85f, col("#2F7BFF"), 0.36f)

        val rnd = Random(5)
        for (i in 0 until 46) {
            val sx = rnd.nextFloat() * w; val sy = rnd.nextFloat() * h
            c.drawCircle(sx, sy, (0.5f + rnd.nextFloat() * 1.1f) * k, fillPaint(withA(0.35f + rnd.nextFloat() * 0.65f, Color.WHITE)))
        }

        val cx = w * 0.46f; val cy = h * 0.52f; val r = h * 0.30f
        val ringRect = RectF(cx - r * 1.95f, cy - r * 0.55f, cx + r * 1.95f, cy + r * 0.55f)
        val ringPaint = strokePaint(0, 3.4f * k)
        ringPaint.shader = lin(cx - r * 2f, 0f, cx + r * 2f, 0f, col("#FF8A7A"), col("#C65CFF"), col("#6F5CFF"))

        c.save(); c.rotate(-20f, cx, cy); c.drawArc(ringRect, 180f, 180f, false, ringPaint); c.restore()
        c.drawCircle(cx, cy, r, shaderPaint(rad(cx - r * 0.35f, cy - r * 0.35f, r * 1.6f, col("#6FA0E8"), col("#140A40"))))
        c.drawCircle(cx, cy, r, strokePaint(withA(0.25f, col("#9FC0FF")), 1.2f * k))
        c.save(); c.rotate(-20f, cx, cy); c.drawArc(ringRect, 0f, 180f, false, ringPaint); c.restore()

        val ins = 1.5f * k
        glow(c, rrPath(ins, ins, w - ins, h - ins, 28f * k - ins),
            lin(0f, 0f, w, h, col("#2F5BFF"), col("#9B5CFF"), col("#2F9BFF")), 0, 2.6f * k, 6f * k, 0.75f)
    }

    private fun col(s: String): Int = Color.parseColor(s)
    private fun withA(a: Float, c: Int): Int =
        Color.argb((a.coerceIn(0f, 1f) * 255f).roundToInt(), Color.red(c), Color.green(c), Color.blue(c))
    private fun mix(a: Int, b: Int, t: Float): Int {
        val u = t.coerceIn(0f, 1f)
        return Color.rgb(
            (Color.red(a) + (Color.red(b) - Color.red(a)) * u).roundToInt(),
            (Color.green(a) + (Color.green(b) - Color.green(a)) * u).roundToInt(),
            (Color.blue(a) + (Color.blue(b) - Color.blue(a)) * u).roundToInt()
        )
    }
    private fun lin(x0: Float, y0: Float, x1: Float, y1: Float, vararg cols: Int): Shader =
        LinearGradient(x0, y0, x1, y1, cols, null, Shader.TileMode.CLAMP)
    private fun rad(cx: Float, cy: Float, r: Float, inner: Int, outer: Int): Shader =
        RadialGradient(cx, cy, max(r, 1f), inner, outer, Shader.TileMode.CLAMP)
    private fun fillPaint(color: Int) = Paint(Paint.ANTI_ALIAS_FLAG).apply { style = Paint.Style.FILL; this.color = color }
    private fun flat(color: Int) = Paint().apply { style = Paint.Style.FILL; this.color = color }
    private fun shaderPaint(sh: Shader) = Paint(Paint.ANTI_ALIAS_FLAG).apply { style = Paint.Style.FILL; shader = sh }
    private fun strokePaint(color: Int, width: Float, cap: Paint.Cap = Paint.Cap.ROUND) = Paint(Paint.ANTI_ALIAS_FLAG).apply {
        style = Paint.Style.STROKE; strokeWidth = width; strokeCap = cap; strokeJoin = Paint.Join.ROUND; this.color = color
    }
    private fun glowDisc(g: Ctx, cx: Float, cy: Float, r: Float, color: Int, a: Float) {
        g.c.drawCircle(cx, cy, r, shaderPaint(rad(cx, cy, r, withA(a, color), withA(0f, color))))
    }
    private fun glow(c: Canvas, path: Path, shader: Shader?, color: Int, width: Float, blur: Float, glowAlpha: Float) {
        val gp = strokePaint(color, width * 2.2f)
        if (shader != null) gp.shader = shader
        gp.alpha = (glowAlpha.coerceIn(0f, 1f) * 255f).toInt()
        gp.maskFilter = BlurMaskFilter(max(blur, 1f), BlurMaskFilter.Blur.NORMAL)
        c.drawPath(path, gp)
        val sp = strokePaint(color, width)
        if (shader != null) sp.shader = shader
        c.drawPath(path, sp)
    }
    private fun rrPath(l: Float, t: Float, r: Float, b: Float, rad: Float): Path {
        val p = Path()
        val rr = max(0f, min(rad, min(r - l, b - t) / 2f))
        p.addRoundRect(RectF(l, t, r, b), rr, rr, Path.Direction.CW)
        return p
    }
    private fun cutPath(l: Float, t: Float, r: Float, b: Float, cut: Float): Path {
        val p = Path()
        p.moveTo(l + cut, t); p.lineTo(r - cut, t); p.lineTo(r, t + cut); p.lineTo(r, b - cut)
        p.lineTo(r - cut, b); p.lineTo(l + cut, b); p.lineTo(l, b - cut); p.lineTo(l, t + cut); p.close()
        return p
    }
    private fun notchPath(w: Float, h: Float, n: Float): Path {
        val p = Path()
        p.moveTo(n, 0f); p.lineTo(w - n, 0f); p.lineTo(w - n, n); p.lineTo(w, n)
        p.lineTo(w, h - n); p.lineTo(w - n, h - n); p.lineTo(w - n, h); p.lineTo(n, h)
        p.lineTo(n, h - n); p.lineTo(0f, h - n); p.lineTo(0f, n); p.lineTo(n, n); p.close()
        return p
    }
}
