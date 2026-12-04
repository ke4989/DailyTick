package top.ke4989.dailytick

import android.content.ActivityNotFoundException
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Handler
import android.os.Looper
import android.util.Log
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.util.TimeZone

/** Available to the shared engine before any FlutterActivity is attached. */
object PlatformChannels {
    private var privacyChannel: MethodChannel? = null

    fun screenLocked() {
        try { privacyChannel?.invokeMethod("screenLocked", null) }
        catch (failure: RuntimeException) { Log.w("DailyTick", "Screen lock signal failed: ${failure.javaClass.simpleName}") }
    }

    fun install(context: Context, engine: FlutterEngine) {
        val mainThread = Handler(Looper.getMainLooper())
        privacyChannel = MethodChannel(engine.dartExecutor.binaryMessenger, "top.ke4989.dailytick/storage-privacy")
        privacyChannel!!.setMethodCallHandler { call, result ->
                if (call.method != "setSecure") {
                    result.notImplemented()
                } else {
                    val enabled = call.arguments as? Boolean
                    if (enabled == null) {
                        result.error("invalid_argument", "需要布尔值", null)
                    } else {
                        val apply = Runnable { result.success(SecureWindows.controller.setEnabled(enabled)) }
                        if (Looper.myLooper() == Looper.getMainLooper()) apply.run()
                        else if (!mainThread.post(apply)) result.success(false)
                    }
                }
            }
        val launcherIcons = AndroidLauncherIcons(context)
        try {
            launcherIcons.initialize()
        } catch (failure: RuntimeException) {
            Log.e("DailyTick", "Launcher icon initialization failed", failure)
        }
        MethodChannel(engine.dartExecutor.binaryMessenger, "top.ke4989.dailytick/launcher-icon")
            .setMethodCallHandler { call, result ->
                try {
                    when (call.method) {
                        "read" -> result.success(launcherIcons.initialize().id)
                        "select" -> result.success(launcherIcons.select(call.arguments as String).id)
                        else -> result.notImplemented()
                    }
                } catch (failure: RuntimeException) {
                    result.error("launcher_icon", "无法读取或切换应用图标", null)
                }
            }
        MethodChannel(engine.dartExecutor.binaryMessenger, "top.ke4989.dailytick/timezone")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "identifier" -> result.success(TimeZone.getDefault().id)
                    else -> result.notImplemented()
                }
            }
        MethodChannel(engine.dartExecutor.binaryMessenger, "top.ke4989.dailytick/external-browser")
            .setMethodCallHandler { call, result ->
                if (call.method != "open") {
                    result.notImplemented()
                } else {
                    val uri = (call.arguments as? String)?.let(Uri::parse)
                    if (uri?.scheme != "https" || uri.host.isNullOrEmpty()) {
                        result.error("invalid_url", "需要有效的 HTTPS 地址", null)
                    } else {
                        val intent = Intent(Intent.ACTION_VIEW, uri).apply {
                            addCategory(Intent.CATEGORY_BROWSABLE)
                            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                            // Resolve a generic HTTPS browser, not a domain-specific app.
                            selector = Intent(Intent.ACTION_VIEW, Uri.parse("https:"))
                                .addCategory(Intent.CATEGORY_BROWSABLE)
                        }
                        try {
                            context.startActivity(intent)
                            result.success(true)
                        } catch (failure: ActivityNotFoundException) {
                            result.success(false)
                        } catch (failure: SecurityException) {
                            result.success(false)
                        }
                    }
                }
            }
        MethodChannel(engine.dartExecutor.binaryMessenger, "top.ke4989.dailytick/installation")
            .setMethodCallHandler { call, result ->
                val file = File(context.noBackupFilesDir, "installation-id")
                when (call.method) {
                    "read" -> result.success(if (file.isFile) file.readText() else null)
                    "write" -> {
                        val value = call.arguments as? String
                        if (value == null) result.error("id", "missing", null)
                        else { file.writeText(value); result.success(null) }
                    }
                    else -> result.notImplemented()
                }
            }
    }
}
