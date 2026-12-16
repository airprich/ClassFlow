package com.classflow.classflow.widget

import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.LinearGradient
import android.graphics.Paint
import android.graphics.RectF
import android.graphics.Shader

data class WidgetDims(val widthDp: Float, val heightDp: Float)

enum class NativeWidgetBg {
    GRADIENT, SOLID, GLASS;

    companion object {
        fun fromId(raw: String?): NativeWidgetBg = when ((raw ?: "").trim().lowercase()) {
            "solid" -> SOLID
            "glass" -> GLASS
            else -> GRADIENT
        }
    }
}

object WidgetBackground {
    private const val MAX_SIDE_PX = 420f

    fun render(dims: WidgetDims, look: WidgetLook, colorA: Int, colorB: Int): Bitmap {
        val w = dims.widthDp.coerceAtLeast(40f)
        val h = dims.heightDp.coerceAtLeast(40f)
        val k = MAX_SIDE_PX / maxOf(w, h)
        val bw = (w * k).toInt().coerceAtLeast(2)
        val bh = (h * k).toInt().coerceAtLeast(2)
        val r = minOf(look.cornerDp * k, minOf(bw, bh) / 2f)

        val bitmap = Bitmap.createBitmap(bw, bh, Bitmap.Config.ARGB_8888)
        val canvas = Canvas(bitmap)
        val rect = RectF(0f, 0f, bw.toFloat(), bh.toFloat())
        val fill = Paint(Paint.ANTI_ALIAS_FLAG)

        when (look.bg) {
            NativeWidgetBg.GRADIENT -> {
                fill.shader = LinearGradient(
                    0f, 0f, bw.toFloat(), bh.toFloat(),
                    colorA, colorB, Shader.TileMode.CLAMP
                )
                fill.alpha = look.alpha
                canvas.drawRoundRect(rect, r, r, fill)
            }
            NativeWidgetBg.SOLID -> {
                fill.color = colorB
                fill.alpha = look.alpha
                canvas.drawRoundRect(rect, r, r, fill)
            }
            NativeWidgetBg.GLASS -> {
                fill.color = look.glassBase
                fill.alpha = (look.alpha * 0.55f).toInt()
                canvas.drawRoundRect(rect, r, r, fill)

                val shine = Paint(Paint.ANTI_ALIAS_FLAG)
                shine.shader = LinearGradient(
                    0f, 0f, 0f, bh * 0.65f,
                    Color.argb((look.alpha * 0.22f).toInt(), 255, 255, 255),
                    Color.TRANSPARENT,
                    Shader.TileMode.CLAMP
                )
                canvas.drawRoundRect(rect, r, r, shine)

                val edge = Paint(Paint.ANTI_ALIAS_FLAG)
                edge.style = Paint.Style.STROKE
                edge.strokeWidth = 2f
                edge.color = Color.argb((look.alpha * 0.35f).toInt(), 255, 255, 255)
                canvas.drawRoundRect(RectF(1f, 1f, bw - 1f, bh - 1f), r, r, edge)
            }
        }
        return bitmap
    }
}
