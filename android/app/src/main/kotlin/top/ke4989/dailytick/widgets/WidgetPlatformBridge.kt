package top.ke4989.dailytick.widgets

import android.content.Context
import android.util.Log
import io.flutter.plugin.common.MethodChannel
import top.ke4989.dailytick.AppRuntime

object WidgetPlatformBridge {
    fun install(context: Context, channel: MethodChannel) {
        channel.setMethodCallHandler { call, result ->
            runWidgetWork(onFailure = { failure ->
                reportWidgetFailure(failure)
                result.error("widget_state_unavailable", "桌面小部件状态暂不可用，请稍后重试", null)
            }) {
                when (call.method) {
                    "ready" -> result.success(AppRuntime.markReady())
                    "protectCache" -> try {
                        WidgetStore.get(context).protectCache()
                        result.success(null)
                    } catch (_: java.io.IOException) {
                        result.error("cache_key_unavailable", "桌面缓存暂时无法加密，请解锁设备后重试", null)
                    }
                    "localDay" -> result.success(WidgetScheduler.today())
                    "dataChanged" -> { WidgetScheduler.refresh(context); result.success(null) }
                    "installed" -> {
                        val live = WidgetRegistry.ids(context)
                        WidgetStore.get(context).prune(live)
                        result.success(live.sorted().map { id ->
                            val habit = WidgetStore.get(context).presentation(id).habit
                            mapOf("id" to id, "kind" to (WidgetRegistry.kind(context, id)?.key ?: "1x1"), "name" to (habit?.optString("name") ?: "未绑定"), "emoji" to (habit?.optString("emoji") ?: ""))
                        })
                    }
                    "configure" -> {
                        val id = call.arguments as Int
                        if (WidgetRegistry.kind(context, id) == null) result.error("widget_missing", "小部件已移除", null)
                        else try {
                            context.startActivity(android.content.Intent(context, WidgetConfigurationActivity::class.java)
                                .addFlags(android.content.Intent.FLAG_ACTIVITY_NEW_TASK)
                                .putExtra(android.appwidget.AppWidgetManager.EXTRA_APPWIDGET_ID, id))
                            result.success(null)
                        } catch (failure: RuntimeException) { result.error("widget_configure", "无法打开小部件设置", null) }
                    }
                    else -> result.notImplemented()
                }
            }
        }
        // A disposable cache/queue I/O failure must not abort the UI engine.
        runWidgetWork {
            WidgetScheduler.ensure(context)
            WidgetScheduler.refresh(context)
        }
        Log.d("DailyTick", "Widget bridge ready")
    }
}
