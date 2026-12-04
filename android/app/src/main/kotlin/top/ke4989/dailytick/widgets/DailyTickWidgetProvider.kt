package top.ke4989.dailytick.widgets

import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.os.Bundle

object WidgetRegistry {
    val providers = linkedMapOf(
        CompactWidgetProvider::class.java to WidgetKind.COMPACT,
        HorizontalWidgetProvider::class.java to WidgetKind.HORIZONTAL,
        TallWidgetProvider::class.java to WidgetKind.TALL,
        SquareWidgetProvider::class.java to WidgetKind.SQUARE,
        WideWidgetProvider::class.java to WidgetKind.WIDE,
    )
    fun ids(context: Context): Set<Int> {
        val manager = AppWidgetManager.getInstance(context)
        return providers.keys.flatMap { manager.getAppWidgetIds(ComponentName(context, it)).toList() }.toSet()
    }
    fun kind(context: Context, id: Int): WidgetKind? {
        val provider = AppWidgetManager.getInstance(context).getAppWidgetInfo(id)?.provider ?: return null
        if (provider.packageName != context.packageName) return null
        return providers.entries.firstOrNull { it.key.name == provider.className }?.value
    }
    internal fun orientations(context: Context, id: Int, options: Bundle): Pair<WidgetSpace, WidgetSpace> {
        val manager = AppWidgetManager.getInstance(context)
        val info = manager.getAppWidgetInfo(id)
        val density = context.resources.displayMetrics.density
        val kind = kind(context, id) ?: WidgetKind.COMPACT
        val fallbackWidth = info?.minWidth?.takeIf { it > 0 }?.div(density) ?: (48f * kind.cellsX)
        val fallbackHeight = info?.minHeight?.takeIf { it > 0 }?.div(density) ?: (48f * kind.cellsY)
        return widgetOrientationSpaces(
            options.getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_WIDTH),
            options.getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_HEIGHT),
            options.getInt(AppWidgetManager.OPTION_APPWIDGET_MAX_WIDTH),
            options.getInt(AppWidgetManager.OPTION_APPWIDGET_MAX_HEIGHT),
            fallbackWidth, fallbackHeight)
    }
}

open class DailyTickWidgetProvider : AppWidgetProvider() {
    override fun onReceive(context: Context, intent: Intent) {
        runWidgetWork { super.onReceive(context, intent) }
    }

    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray) {
        ids.forEach { WidgetRenderer.update(context, it, "onUpdate") }
        WidgetScheduler.refresh(context)
    }
    override fun onAppWidgetOptionsChanged(context: Context, manager: AppWidgetManager, id: Int, options: Bundle) {
        WidgetRenderer.update(context, id, "optionsChanged", options)
        WidgetScheduler.refresh(context)
    }
    override fun onDeleted(context: Context, ids: IntArray) {
        WidgetStore.get(context).remove(ids.toSet())
        WidgetScheduler.ensure(context)
    }
    override fun onEnabled(context: Context) { WidgetScheduler.ensure(context) }
    override fun onDisabled(context: Context) { WidgetScheduler.ensure(context) }
    override fun onRestored(context: Context, oldIds: IntArray, newIds: IntArray) {
        WidgetStore.get(context).restore(oldIds, newIds)
        newIds.forEach { WidgetRenderer.update(context, it, "restored") }
        WidgetScheduler.refresh(context)
    }
}
class CompactWidgetProvider : DailyTickWidgetProvider()
class HorizontalWidgetProvider : DailyTickWidgetProvider()
class TallWidgetProvider : DailyTickWidgetProvider()
class SquareWidgetProvider : DailyTickWidgetProvider()
class WideWidgetProvider : DailyTickWidgetProvider()
