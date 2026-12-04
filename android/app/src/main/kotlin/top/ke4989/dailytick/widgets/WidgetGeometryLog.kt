package top.ke4989.dailytick.widgets

import android.appwidget.AppWidgetManager
import android.content.Context
import android.os.Build
import android.os.Bundle
import android.util.Log

/** Opt in with `adb shell setprop log.tag.DailyTickWidgetGeometry DEBUG`. No habit data. */
internal object WidgetGeometryLog {
    private const val TAG = "DailyTickWidgetGeometry"
    private val previous = mutableMapOf<Pair<Int, String>, String>()

    fun record(context: Context, id: Int, reason: String, options: Bundle, branch: String,
               plans: List<Pair<WidgetSpace, WidgetPlan>>) {
        if (!Log.isLoggable(TAG, Log.DEBUG)) return
        val dpi = context.resources.displayMetrics.densityDpi
        val bounds = listOf(AppWidgetManager.OPTION_APPWIDGET_MIN_WIDTH, AppWidgetManager.OPTION_APPWIDGET_MIN_HEIGHT,
            AppWidgetManager.OPTION_APPWIDGET_MAX_WIDTH, AppWidgetManager.OPTION_APPWIDGET_MAX_HEIGHT).map { options.getInt(it) }
        val variants = plans.map { (space, plan) ->
            "canvasDp=$space surfaceDp=${plan.surface} slots=" + plan.elements.entries.joinToString(";") { (part, element) ->
                "$part:${element.box}" + if (part in WidgetText.parts || part == WidgetPart.RING || part == WidgetPart.HEATMAP)
                    "/bitmap=${widgetRasterSize(element.box, dpi)}" else ""
            }
        }
        val signature = "api=${Build.VERSION.SDK_INT} density=${dpi / 160f} boundsDp=$bounds branch=$branch $variants"
        if (previous.put(id to reason, signature) == signature) return
        Log.d(TAG, "id=$id event=$reason api=${Build.VERSION.SDK_INT} density=${dpi / 160f} " +
            "boundsDp(minW,minH,maxW,maxH)=$bounds branch=$branch update=full root=host_match_parent paddingDp=0 canvasGravity=center")
        variants.forEachIndexed { index, geometry -> Log.d(TAG, "id=$id variant=$index $geometry") }
    }
}
