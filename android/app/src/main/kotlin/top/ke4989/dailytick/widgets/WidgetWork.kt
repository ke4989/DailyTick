package top.ke4989.dailytick.widgets

import android.util.Log
import org.json.JSONException
import java.io.IOException

/** Only external widget-state failures are recoverable here. Never reset state
 * or intercept database/engine/programming failures as a successful operation. */
internal inline fun runWidgetWork(
    onFailure: (Exception) -> Unit = ::reportWidgetFailure,
    action: () -> Unit,
): Boolean {
    try {
        action()
        return true
    } catch (failure: IOException) {
        onFailure(failure)
    } catch (failure: JSONException) {
        onFailure(failure)
    }
    return false
}

internal fun reportWidgetFailure(failure: Exception) {
    // Exception messages/JSON/cache contents may contain personal data.
    Log.e("DailyTick", "Widget state unavailable: ${failure.javaClass.simpleName}")
}
