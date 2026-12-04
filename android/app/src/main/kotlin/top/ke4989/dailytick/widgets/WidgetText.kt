package top.ke4989.dailytick.widgets

import android.content.Context
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Typeface
import android.os.Build
import java.io.File
import android.text.Layout
import android.text.SpannableString
import android.text.Spanned
import android.text.StaticLayout
import android.text.TextPaint
import android.text.TextUtils
import android.text.style.MetricAffectingSpan
import android.util.DisplayMetrics
import android.util.TypedValue
import top.ke4989.dailytick.R
import kotlin.math.ceil
import kotlin.math.max

internal object WidgetText {
    val parts = setOf(WidgetPart.NAME, WidgetPart.DESCRIPTION, WidgetPart.STATUS, WidgetPart.COUNT,
        WidgetPart.WEEK_LABEL, WidgetPart.WEEK, WidgetPart.MONTH_LABEL, WidgetPart.MONTH)
    private val outfits = mutableMapOf<String, Typeface>()
    private val cjk = mutableMapOf<Int, Typeface>()

    fun measure(context: Context, text: String, width: Float, size: Float, maxLines: Int, face: WidgetFace,
                baseScale: Float, metrics: DisplayMetrics): WidgetMetric {
        val textSize = TypedValue.applyDimension(TypedValue.COMPLEX_UNIT_SP, size * baseScale, metrics)
        val pixelWidth = max(1, ceil(width * baseScale * metrics.density).toInt())
        val wrapped = layout(context, text, textSize, pixelWidth, maxLines, false, face)
        val single = layout(context, text, textSize, 1_000_000, 1, false, face)
        val scale = baseScale * metrics.density
        return WidgetMetric(single.getLineWidth(0) / scale, wrapped.height / scale, textSize / scale)
    }

    fun bitmap(context: Context, text: String, raster: WidgetRasterSize, textSizePx: Float, color: Int,
               maxLines: Int, centered: Boolean, face: WidgetFace): Bitmap {
        val bitmap = widgetBitmap(raster)
        val textLayout = layout(context, text, textSizePx, raster.widthPx, maxLines, centered, face, color)
        Canvas(bitmap).apply {
            translate(0f, ((raster.heightPx - textLayout.height) / 2f).coerceAtLeast(0f))
            textLayout.draw(this)
        }
        return bitmap
    }

    private fun layout(context: Context, text: String, textSizePx: Float, widthPx: Int, maxLines: Int,
                       centered: Boolean, face: WidgetFace, color: Int = 0xFF000000.toInt()): StaticLayout {
        val paint = TextPaint(TextPaint.ANTI_ALIAS_FLAG).apply {
            this.color = color
            textSize = textSizePx
            typeface = Typeface.DEFAULT
        }
        return StaticLayout.Builder.obtain(styled(context, text, face), 0, text.length, paint, max(1, widthPx))
            .setAlignment(if (centered) Layout.Alignment.ALIGN_CENTER else Layout.Alignment.ALIGN_NORMAL)
            .setIncludePad(false).setLineSpacing(0f, 1f).setMaxLines(max(1, maxLines))
            .setBreakStrategy(Layout.BREAK_STRATEGY_SIMPLE).setHyphenationFrequency(Layout.HYPHENATION_FREQUENCY_NONE)
            .setEllipsize(TextUtils.TruncateAt.END).build()
    }

    private fun styled(context: Context, text: String, face: WidgetFace): CharSequence {
        val span = SpannableString(text)
        val latin = outfit(context, face)
        val chinese = cjk(context, face)
        var index = 0
        while (index < text.length) {
            val codePoint = text.codePointAt(index)
            val count = Character.charCount(codePoint)
            val typeface = when (widgetGlyphFace(codePoint)) {
                WidgetGlyphFace.LATIN -> latin
                WidgetGlyphFace.CJK -> chinese
                WidgetGlyphFace.EMOJI -> null
            }
            if (typeface != null) span.setSpan(FontSpan(typeface), index, index + count, Spanned.SPAN_EXCLUSIVE_EXCLUSIVE)
            index += count
        }
        return span
    }

    private fun outfit(context: Context, face: WidgetFace): Typeface {
        val file = if (face == WidgetFace.BODY) "Outfit-Regular.ttf" else "Outfit-SemiBold.ttf"
        return outfits.getOrPut(file) {
            Typeface.createFromAsset(context.assets, "flutter_assets/assets/fonts/$file")
        }
    }

    private fun cjk(context: Context, face: WidgetFace): Typeface {
        val weight = if (face == WidgetFace.BODY) 400 else 600
        return cjk.getOrPut(weight) {
            if (Build.VERSION.SDK_INT < 26) Typeface.create("sans-serif", if (weight >= 600) Typeface.BOLD else Typeface.NORMAL)
            else {
                val file = File(context.codeCacheDir, "noto-sans-sc.ttf")
                if (file.length() != 17_773_244L) context.resources.openRawResource(R.font.noto_sans_sc).use { input ->
                    file.outputStream().use { input.copyTo(it) }
                }
                val builder = Typeface.Builder(file).setFontVariationSettings("'wght' $weight")
                if (Build.VERSION.SDK_INT >= 28) builder.setWeight(weight)
                builder.build() ?: throw IllegalStateException("Noto Sans SC 未能按字重 $weight 实例化")
            }
        }
    }

    private class FontSpan(private val typeface: Typeface) : MetricAffectingSpan() {
        override fun updateDrawState(paint: TextPaint) { paint.typeface = typeface }
        override fun updateMeasureState(paint: TextPaint) { paint.typeface = typeface }
    }
}
