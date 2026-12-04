package top.ke4989.dailytick

import android.content.Context
import android.os.Handler
import android.os.Looper
import android.util.Log
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.embedding.engine.dart.DartExecutor
import io.flutter.plugin.common.MethodChannel
import top.ke4989.dailytick.widgets.WidgetPlatformBridge

/** One engine/root isolate/database per process. No service keeps it alive. */
object AppRuntime {
    private var engine: FlutterEngine? = null
    private var ready = false
    private var wantsUi = false
    private val waiting = mutableListOf<() -> Unit>()
    private val handler = Handler(Looper.getMainLooper())
    lateinit var channel: MethodChannel
        private set

    fun engine(context: Context, showUi: Boolean = false): FlutterEngine {
        check(Looper.myLooper() == Looper.getMainLooper())
        if (showUi) wantsUi = true
        engine?.let { return it }
        val created = FlutterEngine(context.applicationContext)
        try {
            PlatformChannels.install(context.applicationContext, created)
            channel = MethodChannel(created.dartExecutor.binaryMessenger, "top.ke4989.dailytick/widgets")
            WidgetPlatformBridge.install(context.applicationContext, channel)
            created.dartExecutor.executeDartEntrypoint(DartExecutor.DartEntrypoint.createDefault())
            // Publish only after setup: later hosts must never reuse a partial engine.
            engine = created
            return created
        } catch (failure: Exception) {
            created.destroy()
            throw failure
        }
    }

    fun markReady(): Boolean {
        ready = true
        val calls = waiting.toList()
        waiting.clear()
        handler.post { calls.forEach { it() } }
        return wantsUi
    }

    fun request(context: Context, method: String, arguments: Any?, result: MethodChannel.Result) {
        var completed = false
        lateinit var send: () -> Unit
        val timeout = Runnable {
            if (!completed) {
                completed = true; waiting.remove(send)
                result.error("runtime_timeout", "操作等待超时", null)
            }
        }
        val bounded = object : MethodChannel.Result {
            override fun success(value: Any?) { if (!completed) { completed = true; handler.removeCallbacks(timeout); result.success(value) } }
            override fun error(code: String, message: String?, details: Any?) { if (!completed) { completed = true; handler.removeCallbacks(timeout); result.error(code, message, details) } }
            override fun notImplemented() { if (!completed) { completed = true; handler.removeCallbacks(timeout); result.notImplemented() } }
        }
        send = { if (!completed) channel.invokeMethod(method, arguments, bounded) }
        try {
            engine(context)
            handler.postDelayed(timeout, 20_000)
            if (ready) send() else waiting.add(send)
        } catch (failure: RuntimeException) {
            bounded.error("runtime_start", "无法启动数据通道", null)
        }
    }

    fun showApp(context: Context) {
        wantsUi = true
        request(context, "showApp", null, object : MethodChannel.Result {
            override fun success(result: Any?) = Unit
            override fun error(code: String, message: String?, details: Any?) {
                Log.e("DailyTick", "App refresh failed: $code")
            }
            override fun notImplemented() { Log.e("DailyTick", "App runtime unavailable") }
        })
    }
}
