package com.classflow.classflow.widget

import android.graphics.Color
import com.classflow.classflow.R

class StyleSpec(
    val text: Int,
    val sub: Int,
    val clock: Int,
    val title: Int,
    val chipRes: Int,
    val leftRemain: Boolean,
    val bottomRow: Boolean,
    val right: RightKind,
    val clockFace: Int,
    val family: String?
)

object StyleSpecs {
    private fun c(s: String): Int = Color.parseColor(s)

    fun of(style: NativeWidgetStyle): StyleSpec = when (style) {
        NativeWidgetStyle.GLASS -> StyleSpec(
            text = c("#FFFFFF"), sub = c("#F3E9FF"), clock = c("#FFFFFF"), title = c("#FFFFFF"),
            chipRes = R.drawable.chip_glass, leftRemain = true, bottomRow = false,
            right = RightKind.NEXT, clockFace = 0, family = null
        )
        NativeWidgetStyle.MINIMAL -> StyleSpec(
            text = c("#FFFFFF"), sub = c("#D5D5DD"), clock = c("#FFFFFF"), title = c("#B9A4FF"),
            chipRes = 0, leftRemain = false, bottomRow = false,
            right = RightKind.REMAIN_LOW, clockFace = 0, family = null
        )
        NativeWidgetStyle.CYBER -> StyleSpec(
            text = c("#FFFFFF"), sub = c("#9FE3FF"), clock = c("#FFFFFF"), title = c("#FFFFFF"),
            chipRes = 0, leftRemain = false, bottomRow = false,
            right = RightKind.NEXT, clockFace = 0, family = null
        )
        NativeWidgetStyle.NATURE -> StyleSpec(
            text = c("#FFFFFF"), sub = c("#E6F0E8"), clock = c("#FFFFFF"), title = c("#FFFFFF"),
            chipRes = 0, leftRemain = false, bottomRow = false,
            right = RightKind.REMAIN, clockFace = 0, family = null
        )
        NativeWidgetStyle.LIQUID -> StyleSpec(
            text = c("#FFFFFF"), sub = c("#EFE4FF"), clock = c("#FFFFFF"), title = c("#FFFFFF"),
            chipRes = 0, leftRemain = false, bottomRow = false,
            right = RightKind.NEXT, clockFace = 0, family = null
        )
        NativeWidgetStyle.DARK_FANTASY -> StyleSpec(
            text = c("#F3EBFF"), sub = c("#CDBBF0"), clock = c("#EDE3FF"), title = c("#F3EBFF"),
            chipRes = 0, leftRemain = false, bottomRow = false,
            right = RightKind.REMAIN, clockFace = 0, family = null
        )
        NativeWidgetStyle.RETRO -> StyleSpec(
            text = c("#FFFFFF"), sub = c("#FFFFFF"), clock = c("#FFD23F"), title = c("#FFB347"),
            chipRes = 0, leftRemain = false, bottomRow = true,
            right = RightKind.NONE, clockFace = 1, family = "monospace"
        )
        NativeWidgetStyle.ELEGANT -> StyleSpec(
            text = c("#F1D58A"), sub = c("#D9BE7A"), clock = c("#F1C75B"), title = c("#E8C066"),
            chipRes = 0, leftRemain = false, bottomRow = false,
            right = RightKind.REMAIN, clockFace = 0, family = null
        )
        NativeWidgetStyle.SPACE -> StyleSpec(
            text = c("#FFFFFF"), sub = c("#C7D2FF"), clock = c("#FFFFFF"), title = c("#FFFFFF"),
            chipRes = 0, leftRemain = false, bottomRow = false,
            right = RightKind.NEXT, clockFace = 0, family = null
        )
        else -> StyleSpec(
            text = c("#FFFFFF"), sub = c("#CDB9FF"), clock = c("#FFFFFF"), title = c("#FFFFFF"),
            chipRes = R.drawable.chip_violet, leftRemain = false, bottomRow = true,
            right = RightKind.NONE, clockFace = 0, family = null
        )
    }
}

fun StyleSpec.recolored(custom: Int): StyleSpec {
    if (custom == 0) return this
    val soft = (custom and 0x00FFFFFF) or (0xCC shl 24)
    return StyleSpec(
        text = custom, sub = soft, clock = custom, title = custom,
        chipRes = chipRes, leftRemain = leftRemain, bottomRow = bottomRow,
        right = right, clockFace = clockFace, family = family
    )
}
