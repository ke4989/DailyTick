package top.ke4989.dailytick.widgets

import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Paint
import android.graphics.RectF
import org.json.JSONArray

internal object WidgetArtwork {
    fun ring(raster: WidgetRasterSize, color: Int, fraction: Float): Bitmap {
        val size = raster.widthPx
        val bitmap = widgetBitmap(raster)
        val canvas = Canvas(bitmap)
        val paint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            style = Paint.Style.STROKE
            strokeWidth = size * 0.075f
            strokeCap = Paint.Cap.ROUND
        }
        val inset = paint.strokeWidth / 2f + 1f
        val oval = RectF(inset, inset, size - inset, size - inset)
        paint.color = (color and 0x00FFFFFF) or 0x38000000
        canvas.drawArc(oval, 0f, 360f, false, paint)
        if (fraction > 0f) {
            paint.color = color or 0xFF000000.toInt()
            canvas.drawArc(oval, -90f, 360f * fraction.coerceIn(0f, 1f), false, paint)
        }
        return bitmap
    }

    fun heatmap(raster: WidgetRasterSize, fills: JSONArray, dashes: JSONArray, today: Int, stroke: Int, scale: Float): Bitmap? {
        if (fills.length() != 24 * 7 || dashes.length() != fills.length()) return null
        val density = raster.densityDpi / 160f
        val gap = WidgetDesign.heatmapGap * scale * density
        val cells = widgetHeatmapCells(raster.widthPx.toFloat(), raster.heightPx.toFloat(), gap)
        val bitmap = widgetBitmap(raster)
        val canvas = Canvas(bitmap)
        val paint = Paint(Paint.ANTI_ALIAS_FLAG)
        val rect = RectF()
        for (column in 0 until 24) {
            for (row in 0 until 7) {
                val index = column * 7 + row
                val box = cells[index]
                val left = box.x
                val top = box.y
                val cell = box.width
                rect.set(left, top, box.right, box.bottom)
                paint.style = Paint.Style.FILL
                paint.color = fills.getInt(index)
                canvas.drawRoundRect(rect, cell * 0.22f, cell * 0.22f, paint)
                val dash = dashes.getInt(index)
                if (dash != 0) {
                    val thickness = (cell * 0.12f).coerceAtLeast(1f)
                    paint.color = dash
                    canvas.drawRoundRect(
                        left + cell * 0.29f,
                        top + (cell - thickness) / 2f,
                        left + cell * 0.71f,
                        top + (cell + thickness) / 2f,
                        thickness / 2f,
                        thickness / 2f,
                        paint,
                    )
                }
                if (index == today) {
                    paint.style = Paint.Style.STROKE
                    paint.strokeWidth = density.coerceAtLeast(1f)
                    paint.color = stroke or 0xFF000000.toInt()
                    val outline = RectF(rect).apply { inset(paint.strokeWidth / 2f, paint.strokeWidth / 2f) }
                    canvas.drawRoundRect(outline, cell * 0.22f, cell * 0.22f, paint)
                }
            }
        }
        return bitmap
    }

}

/** Keep pixels in the sender's density so BitmapDrawable and DIP slots agree in the host. */
internal fun widgetBitmap(raster: WidgetRasterSize): Bitmap =
    Bitmap.createBitmap(raster.widthPx, raster.heightPx, Bitmap.Config.ARGB_8888).apply {
        density = raster.densityDpi
    }
