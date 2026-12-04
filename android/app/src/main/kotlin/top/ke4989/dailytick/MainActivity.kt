package top.ke4989.dailytick

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.os.Build
import android.os.Bundle
import android.util.Log
import android.view.WindowManager
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine

class MainActivity : FlutterFragmentActivity() {
    private val privacyHost = SecureWindowHost { enabled ->
        check(!isDestroyed && !isFinishing)
        if (enabled) window.addFlags(WindowManager.LayoutParams.FLAG_SECURE)
        else window.clearFlags(WindowManager.LayoutParams.FLAG_SECURE)
    }

    private var listeningForScreenOff = false
    private val screenOff = object : BroadcastReceiver() {
        override fun onReceive(context: Context, intent: Intent) {
            if (intent.action == Intent.ACTION_SCREEN_OFF) PlatformChannels.screenLocked()
        }
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        SecureWindows.controller.attach(privacyHost)
        try {
            if (Build.VERSION.SDK_INT >= 33) registerReceiver(screenOff, IntentFilter(Intent.ACTION_SCREEN_OFF), Context.RECEIVER_NOT_EXPORTED)
            else {
                @Suppress("DEPRECATION")
                registerReceiver(screenOff, IntentFilter(Intent.ACTION_SCREEN_OFF))
            }
            listeningForScreenOff = true
        } catch (failure: RuntimeException) {
            Log.w("DailyTick", "Screen lock listener failed: ${failure.javaClass.simpleName}")
        }
    }

    override fun onDestroy() {
        if (listeningForScreenOff) unregisterReceiver(screenOff)
        SecureWindows.controller.detach(privacyHost)
        super.onDestroy()
    }

    override fun provideFlutterEngine(context: Context): FlutterEngine = AppRuntime.engine(context, showUi = true)
    override fun shouldDestroyEngineWithHost(): Boolean = false

    override fun onResume() {
        super.onResume()
        AppRuntime.showApp(this)
    }
}
