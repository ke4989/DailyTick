package top.ke4989.dailytick.widgets

import kotlin.math.max
import kotlin.math.min
import kotlin.math.roundToInt

internal data class WidgetBox(val x: Float, val y: Float, val width: Float, val height: Float) {
    val right get() = x + width
    val bottom get() = y + height
    fun centered(size: Float) = WidgetBox(x + (width - size) / 2, y + (height - size) / 2, size, size)
}
internal enum class WidgetPart { SURFACE, ICON, NAME, DESCRIPTION, STATUS, ACTION, RING, COUNT, CHECK, WEEK_LABEL, WEEK, MONTH_LABEL, MONTH, HEATMAP }
internal enum class WidgetFace { NAME, BODY, NUMBER, EMOJI }
internal data class WidgetMetric(val width: Float, val height: Float, val fontSize: Float)
internal data class WidgetElement(val box: WidgetBox, val fontSize: Float = 0f, val lines: Int = 1, val centered: Boolean = false)
internal data class WidgetContent(val name: String, val description: String, val status: String, val week: String, val month: String, val fields: Int)
internal data class WidgetPlan(val surface: WidgetBox, val elements: Map<WidgetPart, WidgetElement>, val scale: Float)
internal data class WidgetSpace(val width: Float, val height: Float)

/** One density conversion. Zero stays zero so padding is not invented. */
internal fun widgetPixels(dp: Float, density: Float) = if (density <= 0f) 0 else (dp * density).roundToInt().coerceAtLeast(0)

internal fun widgetBitmapPixels(dp: Float, density: Float) = widgetPixels(dp, density).coerceAtLeast(1)

/** Pixel storage carries the sender density; the host resolves its intrinsic size in dp. */
internal data class WidgetRasterSize(val widthPx: Int, val heightPx: Int, val densityDpi: Int)

internal fun widgetRasterSize(box: WidgetBox, densityDpi: Int): WidgetRasterSize {
    val density = densityDpi / 160f
    return WidgetRasterSize(widgetBitmapPixels(box.width, density), widgetBitmapPixels(box.height, density), densityDpi)
}

/** Canonical ordering makes map fallback independent of the order sent by the Launcher. */
internal fun widgetSizeVariants(exact: List<WidgetSpace>, orientations: Pair<WidgetSpace, WidgetSpace>): List<WidgetSpace> =
    exact.filter { it.width.isFinite() && it.height.isFinite() && it.width > 0 && it.height > 0 }
        .ifEmpty { listOf(orientations.first, orientations.second) }.distinct()
        .sortedWith(compareBy<WidgetSpace> { it.width * it.height }.thenBy { it.width }.thenBy { it.height }).take(16)

/** Daily squares and gaps share the composition scale, including at minimum resize sizes. */
internal fun widgetHeatmapCells(width: Float, height: Float, gap: Float): List<WidgetBox> {
    val cell = min((width - gap * 23) / 24, (height - gap * 6) / 7)
    val x = (width - (cell * 24 + gap * 23)) / 2
    val y = (height - (cell * 7 + gap * 6)) / 2
    return (0 until 168).map { index ->
        WidgetBox(x + index / 7 * (cell + gap), y + index % 7 * (cell + gap), cell, cell)
    }
}

/** MIN/MAX describe different orientations; min/min is not a real host allocation. */
internal fun widgetOrientationSpaces(minWidth: Int, minHeight: Int, maxWidth: Int, maxHeight: Int,
                                    fallbackWidth: Float, fallbackHeight: Float): Pair<WidgetSpace, WidgetSpace> {
    val w = if (minWidth > 0) minWidth.toFloat() else fallbackWidth
    val h = if (minHeight > 0) minHeight.toFloat() else fallbackHeight
    return WidgetSpace(w, max(h, maxHeight.toFloat())) to WidgetSpace(max(w, maxWidth.toFloat()), h)
}

/** All coordinates are reference units until one uniform transform into the host. */
internal object WidgetLayout {
    fun referenceWidth(kind: WidgetKind) = when (kind) {
        WidgetKind.COMPACT -> WidgetDesign.compactWidth
        WidgetKind.HORIZONTAL -> WidgetDesign.horizontalWidth
        WidgetKind.TALL -> WidgetDesign.tallWidth
        WidgetKind.SQUARE -> WidgetDesign.squareWidth
        WidgetKind.WIDE -> WidgetDesign.wideWidth
    }

    fun surface(kind: WidgetKind, width: Float, height: Float): WidgetBox {
        val aspect = kind.cellsX.toFloat() / kind.cellsY
        val w = min(width, height * aspect)
        val h = w / aspect
        return WidgetBox((width - w) / 2, (height - h) / 2, w, h)
    }

    fun plan(kind: WidgetKind, width: Float, height: Float, content: WidgetContent,
             measure: (String, Float, Float, Int, WidgetFace) -> WidgetMetric): WidgetPlan {
        val card = surface(kind, width, height)
        val parts = linkedMapOf<WidgetPart, WidgetElement>()
        var refWidth = referenceWidth(kind)
        val p = WidgetDesign.contentPadding
        val gap = WidgetDesign.contentGap
        fun text(part: WidgetPart, value: String, x: Float, y: Float, w: Float, size: Float,
                 lines: Int = 1, face: WidgetFace = WidgetFace.BODY, center: Boolean = false): Float {
            val metric = measure(value, w, size, lines, face)
            parts[part] = WidgetElement(WidgetBox(x, y, w, metric.height), metric.fontSize, lines, center)
            return metric.height
        }
        fun ring(x: Float, y: Float, diameter: Float, compact: Boolean = false) {
            val box = WidgetBox(x, y, diameter, diameter)
            parts[WidgetPart.RING] = WidgetElement(box)
            parts[WidgetPart.CHECK] = WidgetElement(box.centered(diameter * .36f))
            if (!compact) {
                val size = if (diameter >= WidgetDesign.statisticsHeight) WidgetDesign.ringCountSize else WidgetDesign.smallRingCountSize
                val metric = measure("888", diameter, size, 1, WidgetFace.NUMBER)
                parts[WidgetPart.COUNT] = WidgetElement(box, metric.fontSize, centered = true)
            }
        }
        fun icon(x: Float, y: Float, extent: Float, size: Float) {
            val metric = measure("✓", extent, size, 1, WidgetFace.EMOJI)
            parts[WidgetPart.ICON] = WidgetElement(WidgetBox(x, y, extent, extent), metric.fontSize, centered = true)
        }
        val period = content.fields and WidgetFields.PERIOD != 0
        val desc = if (content.fields and WidgetFields.DESCRIPTION != 0) content.description else ""
        val refHeight: Float
        when (kind) {
            WidgetKind.COMPACT -> {
                refHeight = refWidth
                val side = WidgetDesign.compactRing
                ring((refWidth-side)/2, (refHeight-side)/2, side, true)
                icon((refWidth-side)/2, (refHeight-side)/2, side, WidgetDesign.compactEmojiSize)
                if (content.status.isNotEmpty()) {
                    val h = measure(content.status, refWidth-8, 8f, 1, WidgetFace.BODY).height
                    text(WidgetPart.STATUS, content.status, 4f, refHeight-h-1f, refWidth-8, 8f, center=true)
                }
            }
            WidgetKind.HORIZONTAL -> {
                val side = WidgetDesign.horizontalRing
                val tile = WidgetDesign.tileExtent
                val left = p+tile+gap
                val w = refWidth-p-side-gap-left
                val name = measure(content.name, w, WidgetDesign.titleSize, 1, WidgetFace.NAME)
                val status = if (content.status.isNotEmpty()) measure(content.status, w, WidgetDesign.statusSize, 1, WidgetFace.BODY).height+2f else 0f
                refHeight = max(68f, name.height+status+2*p)
                icon(p, (refHeight-tile)/2, tile, WidgetDesign.tileEmojiSize)
                ring(refWidth-p-side, (refHeight-side)/2, side)
                val top = (refHeight-name.height-status)/2
                text(WidgetPart.NAME, content.name, left, top, w, WidgetDesign.titleSize, face=WidgetFace.NAME)
                if (status>0) text(WidgetPart.STATUS, content.status, left, top+name.height+2f, w, WidgetDesign.statusSize)
            }
            WidgetKind.TALL -> {
                val tile = WidgetDesign.tileExtent
                val side = WidgetDesign.tallRing
                val w = refWidth-16f
                val name = measure(content.name, w, WidgetDesign.tallTitleSize, 3, WidgetFace.NAME)
                val status = if (content.status.isNotEmpty()) measure(content.status, w, WidgetDesign.statusSize, 1, WidgetFace.BODY).height+2f else 0f
                val nameTop = WidgetDesign.tallTop+tile+WidgetDesign.tallGap
                val ringTop = nameTop+name.height+status+WidgetDesign.tallGap
                refHeight = ringTop+side+WidgetDesign.tallTop
                icon((refWidth-tile)/2, WidgetDesign.tallTop, tile, WidgetDesign.tallEmojiSize)
                text(WidgetPart.NAME, content.name, 8f, nameTop, w, WidgetDesign.tallTitleSize, 3, WidgetFace.NAME, true)
                if (status>0) text(WidgetPart.STATUS, content.status, 8f, nameTop+name.height+2f, w, WidgetDesign.statusSize, center=true)
                ring((refWidth-side)/2, ringTop, side)
            }
            WidgetKind.SQUARE -> {
                val side = WidgetDesign.squareRing
                val w = refWidth-2*p-side-gap
                val name = measure(content.name, w-2f, WidgetDesign.titleSize, 2, WidgetFace.NAME)
                val description = if (desc.isNotEmpty()) measure(desc, w-2f, WidgetDesign.captionSize, 2, WidgetFace.BODY).height+WidgetDesign.descriptionGap else 0f
                val status = if (content.status.isNotEmpty()) measure(content.status, w-2f, WidgetDesign.statusSize, 2, WidgetFace.BODY).height+2f else 0f
                val textHeight = name.height+description+status
                val header = max(side, textHeight)
                val shift = if (period) WidgetDesign.squareGroupShift else 0f
                val top = p+(header-textHeight)/2-shift
                text(WidgetPart.NAME, content.name, p+2f, top, w-2f, WidgetDesign.titleSize, 2, WidgetFace.NAME)
                if (description>0) text(WidgetPart.DESCRIPTION, desc, p+2f, top+name.height+WidgetDesign.descriptionGap, w-2f, WidgetDesign.captionSize, 2)
                if (status>0) text(WidgetPart.STATUS, content.status, p+2f, top+name.height+description+2f, w-2f, WidgetDesign.statusSize, 2)
                ring(refWidth-p-side, p+(header-side)/2-shift, side)
                var rowHeight = 0f
                if (period) {
                    val colWidth = (refWidth-2*p-18f)/2
                    val y = p+header+gap+shift
                    val labelHeight = measure("本周", colWidth, WidgetDesign.captionSize, 1, WidgetFace.BODY).height
                    val numberOffset = max(WidgetDesign.statisticsValueTop, labelHeight+2f)
                    val weekHeight = measure(content.week, colWidth, WidgetDesign.periodValueSize, 1, WidgetFace.NUMBER).height
                    rowHeight = max(WidgetDesign.statisticsHeight, numberOffset+weekHeight)
                    text(WidgetPart.WEEK_LABEL, "本周", p, y, colWidth, WidgetDesign.captionSize)
                    text(WidgetPart.MONTH_LABEL, "本月", p+colWidth+18f, y, colWidth, WidgetDesign.captionSize)
                    text(WidgetPart.WEEK, content.week, p, y+numberOffset, colWidth, WidgetDesign.periodValueSize, face=WidgetFace.NUMBER)
                    text(WidgetPart.MONTH, content.month, p+colWidth+18f, y+numberOffset, colWidth, WidgetDesign.periodValueSize, face=WidgetFace.NUMBER)
                }
                refHeight = 2*p+header+if (period) gap+rowHeight else 0f
            }
            WidgetKind.WIDE -> {
                val tile = WidgetDesign.tileExtent
                val side = WidgetDesign.wideRing
                val labelW = measure("本周", 1000f, WidgetDesign.captionSize, 1, WidgetFace.BODY).width
                val weekW = measure(content.week, 1000f, WidgetDesign.inlineValueSize, 1, WidgetFace.NUMBER).width
                val monthW = measure(content.month, 1000f, WidgetDesign.inlineValueSize, 1, WidgetFace.NUMBER).width
                val periodsW = if (period) 2*labelW+weekW+monthW+2*WidgetDesign.descriptionGap+WidgetDesign.inlineGap else 0f
                val nameMin = measure("习…", 1000f, WidgetDesign.titleSize, 1, WidgetFace.NAME).width
                refWidth = max(refWidth, 2*p+tile+gap+nameMin+gap+periodsW+if (period) p+side else side)
                val nameX = p+tile+gap
                val periodX = refWidth-p-side-p-periodsW
                val nameRight = if (period) periodX-gap else refWidth-p-side-gap
                val nameW = nameRight-nameX
                val name = measure(content.name, nameW, WidgetDesign.titleSize, 1, WidgetFace.NAME)
                val statusH = if (content.status.isNotEmpty()) measure(content.status, nameW, WidgetDesign.statusSize, 2, WidgetFace.BODY).height+2f else 0f
                val header = max(side, name.height+statusH)
                val top = WidgetDesign.wideTop
                val mid = top+header/2
                icon(p, mid-tile/2, tile, WidgetDesign.tileEmojiSize)
                ring(refWidth-p-side, mid-side/2, side)
                text(WidgetPart.NAME, content.name, nameX, mid-(name.height+statusH)/2, nameW, WidgetDesign.titleSize, face=WidgetFace.NAME)
                if (statusH>0) text(WidgetPart.STATUS, content.status, nameX, mid-(name.height+statusH)/2+name.height+2f, nameW, WidgetDesign.statusSize, 2)
                if (period) {
                    fun inline(part: WidgetPart, value: String, x: Float, w: Float, size: Float, face: WidgetFace) {
                        val h = measure(value, w, size, 1, face).height
                        text(part, value, x, mid-h/2, w, size, face=face)
                    }
                    inline(WidgetPart.WEEK_LABEL,"本周",periodX,labelW,WidgetDesign.captionSize,WidgetFace.BODY)
                    val weekX=periodX+labelW+WidgetDesign.descriptionGap
                    inline(WidgetPart.WEEK,content.week,weekX,weekW,WidgetDesign.inlineValueSize,WidgetFace.NUMBER)
                    val monthX=weekX+weekW+WidgetDesign.inlineGap
                    inline(WidgetPart.MONTH_LABEL,"本月",monthX,labelW,WidgetDesign.captionSize,WidgetFace.BODY)
                    inline(WidgetPart.MONTH,content.month,monthX+labelW+WidgetDesign.descriptionGap,monthW,WidgetDesign.inlineValueSize,WidgetFace.NUMBER)
                }
                var heatHeight=0f
                if (content.fields and WidgetFields.HEATMAP!=0) {
                    val w=refWidth-2*p
                    val cell=(w-23*WidgetDesign.heatmapGap)/24
                    heatHeight=7*cell+6*WidgetDesign.heatmapGap
                    parts[WidgetPart.HEATMAP]=WidgetElement(WidgetBox(p,top+header+gap,w,heatHeight))
                }
                refHeight=top+header+(if (heatHeight>0) gap+heatHeight else 0f)+p
            }
        }
        val scale=min(card.width/refWidth,card.height/refHeight)
        val ox=card.x+(card.width-refWidth*scale)/2
        val oy=card.y+(card.height-refHeight*scale)/2
        val transformed=parts.mapValues { (_,e) -> e.copy(box=WidgetBox(ox+e.box.x*scale,oy+e.box.y*scale,e.box.width*scale,e.box.height*scale),fontSize=e.fontSize*scale) }.toMutableMap()
        val ring=transformed.getValue(WidgetPart.RING).box
        val touch=min(WidgetDesign.minimumTouchExtent,min(card.width,card.height)).coerceAtLeast(ring.width)
        val tx=(ring.x+(ring.width-touch)/2).coerceIn(card.x,card.right-touch)
        val ty=(ring.y+(ring.height-touch)/2).coerceIn(card.y,card.bottom-touch)
        transformed[WidgetPart.ACTION]=WidgetElement(WidgetBox(tx,ty,touch,touch))
        transformed[WidgetPart.SURFACE]=WidgetElement(card)
        return WidgetPlan(card,transformed,scale)
    }
}
