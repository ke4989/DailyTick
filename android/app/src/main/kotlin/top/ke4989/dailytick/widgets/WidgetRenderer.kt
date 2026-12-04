package top.ke4989.dailytick.widgets

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.Intent
import android.content.res.Configuration
import android.graphics.Bitmap
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.util.SizeF
import android.util.TypedValue
import android.view.Gravity
import android.view.View
import android.widget.RemoteViews
import org.json.JSONArray
import org.json.JSONObject
import top.ke4989.dailytick.MainActivity
import top.ke4989.dailytick.R

object WidgetRenderer {
    private val flags = PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
    private val slots = mapOf(
        WidgetPart.SURFACE to (R.id.widget_surface_slot to R.id.widget_surface),
        WidgetPart.ICON to (R.id.widget_icon_slot to R.id.widget_emoji),
        WidgetPart.NAME to (R.id.widget_name_slot to R.id.widget_name),
        WidgetPart.DESCRIPTION to (R.id.widget_description_slot to R.id.widget_description),
        WidgetPart.STATUS to (R.id.widget_status_slot to R.id.widget_status),
        WidgetPart.ACTION to (R.id.widget_action_slot to R.id.widget_action),
        WidgetPart.RING to (R.id.widget_ring_slot to R.id.widget_ring),
        WidgetPart.COUNT to (R.id.widget_count_slot to R.id.widget_count),
        WidgetPart.CHECK to (R.id.widget_check_slot to R.id.widget_check),
        WidgetPart.WEEK_LABEL to (R.id.widget_week_label_slot to R.id.widget_week_label),
        WidgetPart.WEEK to (R.id.widget_week_slot to R.id.widget_week),
        WidgetPart.MONTH_LABEL to (R.id.widget_month_label_slot to R.id.widget_month_label),
        WidgetPart.MONTH to (R.id.widget_month_slot to R.id.widget_month),
        WidgetPart.HEATMAP to (R.id.widget_heatmap_slot to R.id.widget_heatmap),
    )

    fun configureIntent(context: Context, id: Int): PendingIntent = PendingIntent.getActivity(context, id,
        Intent(context, WidgetConfigurationActivity::class.java)
            .setData(Uri.parse("dailytick-widget://configure/$id"))
            .putExtra(AppWidgetManager.EXTRA_APPWIDGET_ID, id), flags)

    private fun openIntent(context: Context, id: Int): PendingIntent = PendingIntent.getActivity(context, id,
        Intent(context, MainActivity::class.java).setData(Uri.parse("dailytick-widget://open/$id"))
            .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP or Intent.FLAG_ACTIVITY_SINGLE_TOP), flags)

    private fun checkIntent(context: Context, config: WidgetConfig): PendingIntent = PendingIntent.getBroadcast(context, config.id,
        Intent(context, WidgetActionReceiver::class.java).setAction(WidgetActionReceiver.CHECK)
            .setData(Uri.parse("dailytick-widget://check/${config.id}/${config.nonce}"))
            .putExtra(AppWidgetManager.EXTRA_APPWIDGET_ID, config.id).putExtra("nonce", config.nonce), flags)

    fun updateAll(context: Context) { WidgetRegistry.ids(context).forEach { update(context, it) } }

    fun update(caller: Context, id: Int, reason: String = "refresh", suppliedOptions: Bundle? = null) {
        // Configuration Activity, receiver and headless job must use the same raster metrics.
        val context = caller.applicationContext
        val kind = WidgetRegistry.kind(context, id) ?: return
        val manager = AppWidgetManager.getInstance(context)
        val options = suppliedOptions ?: manager.getAppWidgetOptions(id)
        val presentation = WidgetStore.get(context).presentation(id)
        val fresh = presentation.day == WidgetScheduler.today()
        val habit = presentation.habit
        val fields = kind.displayFields(presentation.config?.fields ?: kind.defaultFields(0))
        val visibleFields = if (fresh && habit != null) fields else fields and (WidgetFields.PERIOD or WidgetFields.HEATMAP).inv()
        val message = widgetStatus(presentation.config != null, presentation.error, presentation.executing, presentation.pending, fresh, habit?.optString("status") ?: "missing")
        val content = WidgetContent(habit?.optString("name")?.ifBlank { "未命名习惯" } ?: "选择习惯",
            habit?.optString("description").orEmpty(), message, habit?.optLong("week")?.toString().orEmpty(),
            habit?.optLong("month")?.toString().orEmpty(), visibleFields)
        val orientations = WidgetRegistry.orientations(context, id, options)
        val exact = if (Build.VERSION.SDK_INT >= 31) {
            @Suppress("DEPRECATION")
            val sizes = if (Build.VERSION.SDK_INT >= 33) options.getParcelableArrayList(AppWidgetManager.OPTION_APPWIDGET_SIZES, SizeF::class.java)
                else options.getParcelableArrayList<SizeF>(AppWidgetManager.OPTION_APPWIDGET_SIZES)
            sizes.orEmpty().filter { it.width.isFinite() && it.height.isFinite() && it.width > 0 && it.height > 0 }.distinct()
        } else emptyList()
        val spaces = if (Build.VERSION.SDK_INT >= 31) widgetSizeVariants(exact.map { WidgetSpace(it.width, it.height) }, orientations)
            else listOf(orientations.first, orientations.second)
        val plans = spaces.map { space -> space to plan(context, kind, space, content) }
        val theme = habit?.optLong("theme")?.toInt() ?: context.getColor(R.color.widget_ink)
        val count = habit?.optLong("count") ?: 0L
        val target = habit?.optLong("target", 1) ?: 1L
        val fraction = if (!fresh || target <= 0) 0f else (count.toFloat() / target.toFloat()).coerceIn(0f, 1f)
        val dark = context.resources.configuration.uiMode and Configuration.UI_MODE_NIGHT_MASK == Configuration.UI_MODE_NIGHT_YES
        val variants = plans.map { (space, plan) -> render(context, id, kind, space, plan, content, presentation, fresh, theme, fraction, dark) }
        val views = if (Build.VERSION.SDK_INT >= 31) RemoteViews(spaces.map { SizeF(it.width, it.height) }.zip(variants).toMap())
            else RemoteViews(variants[1], variants[0]) // landscape, portrait
        manager.updateAppWidget(id, views)
        WidgetGeometryLog.record(context, id, reason, options, if (exact.isNotEmpty()) "exact" else "bounds", plans)
    }

    private fun plan(context: Context, kind: WidgetKind, space: WidgetSpace, content: WidgetContent): WidgetPlan {
        val metrics = context.resources.displayMetrics
        val baseScale = WidgetLayout.surface(kind, space.width, space.height).width / WidgetLayout.referenceWidth(kind)
        return WidgetLayout.plan(kind, space.width, space.height, content) { text, width, size, maxLines, family ->
            WidgetText.measure(context, text, width, size, maxLines, family, baseScale, metrics)
        }
    }

    private fun render(context: Context, id: Int, kind: WidgetKind, space: WidgetSpace, plan: WidgetPlan, content: WidgetContent,
                       presentation: WidgetPresentation, fresh: Boolean, theme: Int, fraction: Float, dark: Boolean): RemoteViews {
        val views = RemoteViews(context.packageName, R.layout.widget_board)
        val densityDpi = context.resources.displayMetrics.densityDpi
        val density = densityDpi / 160f
        if (Build.VERSION.SDK_INT >= 31) {
            views.setViewLayoutWidth(R.id.widget_canvas, space.width, TypedValue.COMPLEX_UNIT_DIP)
            views.setViewLayoutHeight(R.id.widget_canvas, space.height, TypedValue.COMPLEX_UNIT_DIP)
        }
        val habit = presentation.habit
        val config = presentation.config
        val status = habit?.optString("status") ?: "missing"
        val count = habit?.optLong("count") ?: 0L
        val target = habit?.optLong("target",1) ?: 1L
        val done = fresh && habit != null && status == "active" && target > 0 && count >= target
        val actionable = config != null && habit != null && (status == "active" || (!fresh && status != "archived"))
        views.setViewVisibility(R.id.widget_prompt, View.GONE)
        slots.forEach { (part, ids) ->
            val element = plan.elements[part]
            val visible = element != null && when (part) {
                WidgetPart.ICON -> showsHabitIcon(kind, done)
                WidgetPart.COUNT -> !done && fresh && habit != null
                WidgetPart.CHECK -> showsCompletionMark(kind, done)
                WidgetPart.HEATMAP -> fresh && habit != null
                else -> true
            }
            views.setViewVisibility(ids.first, if (visible) View.VISIBLE else View.GONE)
            if (element != null) {
                val b=element.box
                place(views, ids.first, b, space, density)
                if (part == WidgetPart.ICON && element.fontSize > 0) {
                    views.setTextViewTextSize(R.id.widget_emoji, TypedValue.COMPLEX_UNIT_DIP, element.fontSize)
                    views.setInt(R.id.widget_emoji, "setGravity", Gravity.CENTER)
                }
                val label = text(part, content, fresh, habit != null, count)
                if (label != null && element.fontSize > 0) {
                    val color = if (part == WidgetPart.NAME) context.getColor(R.color.widget_ink)
                        else if (part == WidgetPart.COUNT || part == WidgetPart.WEEK || part == WidgetPart.MONTH) theme
                        else context.getColor(R.color.widget_muted)
                    views.setImageViewBitmap(ids.second, WidgetText.bitmap(context, label, widgetRasterSize(b, densityDpi),
                        element.fontSize * density, color, element.lines, element.centered, face(part)))
                    views.setContentDescription(ids.second, label)
                }
            }
        }
        val ringBox = plan.elements.getValue(WidgetPart.RING).box
        views.setImageViewBitmap(R.id.widget_ring, WidgetArtwork.ring(widgetRasterSize(ringBox, densityDpi), theme, fraction))
        views.setInt(R.id.widget_check,"setColorFilter",theme)
        views.setTextViewText(R.id.widget_emoji,habit?.optString("emoji")?.ifEmpty { "✓" } ?: "+")
        views.setViewVisibility(R.id.widget_tile,if (kind==WidgetKind.COMPACT) View.GONE else View.VISIBLE)
        views.setInt(R.id.widget_tile,"setColorFilter",habit?.optLong("tile")?.toInt() ?: theme)
        val heat = plan.elements[WidgetPart.HEATMAP]
        val heatmap = if (heat != null && fresh && habit != null) heatmap(habit, dark, theme, widgetRasterSize(heat.box, densityDpi), plan.scale) else null
        if (heatmap != null) views.setImageViewBitmap(R.id.widget_heatmap, heatmap)
        val configure=config==null || (habit==null && fresh)
        val action=when { configure -> configureIntent(context,id); actionable -> checkIntent(context,config); else -> openIntent(context,id) }
        views.setOnClickPendingIntent(R.id.widget_action,action)
        views.setOnClickPendingIntent(R.id.widget_root,if (kind==WidgetKind.COMPACT) action else if (configure) configureIntent(context,id) else openIntent(context,id))
        val dayCount=if (fresh && habit!=null) "$count / $target" else "等待更新"
        views.setContentDescription(R.id.widget_action,"${content.name}，${if (actionable) "增加一次今日打卡" else content.status}，$dayCount")
        val periodText=if (content.fields and WidgetFields.PERIOD!=0) "，本周${content.week}天，本月${content.month}天" else ""
        views.setContentDescription(R.id.widget_root,"${content.name}，$dayCount${if (content.status.isEmpty()) "" else "，${content.status}"}$periodText")
        return views
    }

    private fun face(part: WidgetPart) = when (part) {
        WidgetPart.NAME -> WidgetFace.NAME
        WidgetPart.COUNT, WidgetPart.WEEK, WidgetPart.MONTH -> WidgetFace.NUMBER
        else -> WidgetFace.BODY
    }

    private fun text(part: WidgetPart, content: WidgetContent, fresh: Boolean, hasHabit: Boolean, count: Long) = when (part) {
        WidgetPart.NAME -> content.name
        WidgetPart.DESCRIPTION -> content.description
        WidgetPart.STATUS -> content.status
        WidgetPart.COUNT -> if (fresh && hasHabit) count.toString() else ""
        WidgetPart.WEEK_LABEL -> "本周"
        WidgetPart.MONTH_LABEL -> "本月"
        WidgetPart.WEEK -> content.week
        WidgetPart.MONTH -> content.month
        else -> null
    }

    private fun place(views: RemoteViews, slot: Int, box: WidgetBox, space: WidgetSpace, density: Float) {
        if (Build.VERSION.SDK_INT >= 31) {
            views.setViewPadding(slot, 0, 0, 0, 0)
            views.setViewLayoutWidth(slot, box.width, TypedValue.COMPLEX_UNIT_DIP)
            views.setViewLayoutHeight(slot, box.height, TypedValue.COMPLEX_UNIT_DIP)
            views.setViewLayoutMargin(slot, RemoteViews.MARGIN_LEFT, box.x, TypedValue.COMPLEX_UNIT_DIP)
            views.setViewLayoutMargin(slot, RemoteViews.MARGIN_TOP, box.y, TypedValue.COMPLEX_UNIT_DIP)
            views.setViewLayoutMargin(slot, RemoteViews.MARGIN_RIGHT, 0f, TypedValue.COMPLEX_UNIT_DIP)
            views.setViewLayoutMargin(slot, RemoteViews.MARGIN_BOTTOM, 0f, TypedValue.COMPLEX_UNIT_DIP)
        } else {
            views.setViewPadding(slot, widgetPixels(box.x, density), widgetPixels(box.y, density),
                widgetPixels((space.width - box.right).coerceAtLeast(0f), density), widgetPixels((space.height - box.bottom).coerceAtLeast(0f), density))
        }
    }

    private fun heatmap(habit: JSONObject, dark: Boolean, theme: Int, raster: WidgetRasterSize, scale: Float): Bitmap? {
        val fills=habit.optJSONArray(if (dark) "cellsDark" else "cellsLight") ?: return null
        val dashes=habit.optJSONArray(if (dark) "dashDark" else "dashLight") ?: JSONArray()
        return WidgetArtwork.heatmap(raster, fills, dashes, habit.optInt("todayIndex", -1), theme, scale)
    }
}
