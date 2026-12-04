package top.ke4989.dailytick.widgets

import android.app.AlarmManager
import android.app.PendingIntent
import android.app.job.JobInfo
import android.app.job.JobParameters
import android.app.job.JobScheduler
import android.app.job.JobService
import android.content.BroadcastReceiver
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.os.Handler
import android.os.Looper
import android.util.Log
import io.flutter.plugin.common.MethodChannel
import top.ke4989.dailytick.AppRuntime
import java.text.SimpleDateFormat
import java.util.Calendar
import java.util.Date
import java.util.Locale
import java.util.UUID

object WidgetScheduler {
    const val PERIODIC_JOB = 202101
    const val WORK_JOB = 202102
    private const val MIDNIGHT = "top.ke4989.dailytick.widgets.MIDNIGHT"
    var revision = 0L
        private set

    fun today(): String = SimpleDateFormat("yyyy-MM-dd", Locale.ROOT).format(Date())
    private fun scheduler(context: Context) = context.getSystemService(JobScheduler::class.java)
    private fun midnightIntent(context: Context) = PendingIntent.getBroadcast(context, 202103,
        Intent(context, WidgetSystemReceiver::class.java).setAction(MIDNIGHT),
        PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)

    fun ensure(context: Context) {
        val scheduler = scheduler(context)
        val alarms = context.getSystemService(AlarmManager::class.java)
        if (WidgetRegistry.ids(context).isEmpty()) {
            scheduler.cancel(PERIODIC_JOB); scheduler.cancel(WORK_JOB)
            alarms.cancel(midnightIntent(context))
            return
        }
        if (scheduler.getPendingJob(PERIODIC_JOB) == null) {
            val periodic = JobInfo.Builder(PERIODIC_JOB, ComponentName(context, WidgetJobService::class.java))
                .setPeriodic(30 * 60 * 1000L).setPersisted(true).build()
            if (scheduler.schedule(periodic) != JobScheduler.RESULT_SUCCESS) Log.e("DailyTick", "Periodic widget refresh not scheduled")
        }
        val next = Calendar.getInstance().apply {
            add(Calendar.DAY_OF_YEAR, 1)
            set(Calendar.HOUR_OF_DAY, 0); set(Calendar.MINUTE, 0); set(Calendar.SECOND, 0); set(Calendar.MILLISECOND, 0)
        }
        // Inexact, non-waking alarm; no exact-alarm permission or keepalive.
        alarms.setWindow(AlarmManager.RTC, next.timeInMillis, 20 * 60 * 1000L, midnightIntent(context))
    }

    fun refresh(context: Context) {
        if (WidgetRegistry.ids(context).isEmpty()) { ensure(context); return }
        revision++
        WidgetStore.get(context).markDirty()
        if (WidgetJobService.running) return
        ensure(context)
        if (!scheduleWork(context)) {
            WidgetRegistry.ids(context).forEach { WidgetStore.get(context).error(it, "等待系统安排更新") }
            WidgetRenderer.updateAll(context)
        }
    }

    private fun scheduleWork(context: Context): Boolean {
        val scheduler = scheduler(context)
        val component = ComponentName(context, WidgetJobService::class.java)
        if (android.os.Build.VERSION.SDK_INT >= 31) {
            for (persist in listOf(true, false)) {
                try {
                    val builder = JobInfo.Builder(WORK_JOB, component)
                        .setExpedited(true)
                        .setBackoffCriteria(30_000, JobInfo.BACKOFF_POLICY_EXPONENTIAL)
                    if (persist) builder.setPersisted(true)
                    if (scheduler.schedule(builder.build()) == JobScheduler.RESULT_SUCCESS) return true
                } catch (rejected: IllegalArgumentException) {
                    Log.w("DailyTick", "Expedited widget job was not accepted", rejected)
                }
            }
        }
        val deferred = JobInfo.Builder(WORK_JOB, component)
            .setOverrideDeadline(1000).setPersisted(true)
            .setBackoffCriteria(30_000, JobInfo.BACKOFF_POLICY_EXPONENTIAL).build()
        return scheduler.schedule(deferred) == JobScheduler.RESULT_SUCCESS
    }

    fun request(context: Context, method: String, arguments: Map<String, String>, done: (Outcome) -> Unit) {
        AppRuntime.request(context, method, arguments, object : MethodChannel.Result {
            override fun success(result: Any?) { done(Outcome.Success(result)) }
            override fun error(code: String, message: String?, details: Any?) { Log.e("DailyTick", "Widget operation failed: $code"); done(Outcome.Failure(code)) }
            override fun notImplemented() { done(Outcome.Failure()) }
        })
    }
}

sealed interface Outcome { class Success(val value: Any?) : Outcome; class Failure(val code: String? = null) : Outcome }
inline fun Outcome.success(block: (Any?) -> Unit) { if (this is Outcome.Success) block(value) }
inline fun Outcome.failure(block: () -> Unit) { if (this is Outcome.Failure) block() }

/** Bounded system job. Durable UUID receipts make interruption/retry safe. */
class WidgetJobService : JobService() {
    private val jobs = linkedMapOf<Int, JobParameters>()
    private val handler = Handler(Looper.getMainLooper())
    private var generation = 0
    private var working = false

    override fun onStartJob(parameters: JobParameters): Boolean {
        jobs[parameters.jobId] = parameters
        if (!working) {
            working = true; running = true
            val token = ++generation
            guard(token) {
                WidgetStore.get(this).prune(WidgetRegistry.ids(this))
                handler.postDelayed({
                    if (!valid(token)) return@postDelayed
                    guard(token) { uncertain(); finish(true) }
                }, 25_000)
                drain(token)
            }
        }
        return true
    }
    private fun valid(token: Int) = working && generation == token

    private fun guard(token: Int, action: () -> Unit) {
        runWidgetWork(onFailure = { failure ->
            reportWidgetFailure(failure)
            // Preserve durable work for the existing system retry/backoff.
            // A late callback must not finish a newer job.
            if (valid(token)) {
                executingOperationId = null
                finish(true)
            }
        }, action = action)
    }

    private fun drain(token: Int) {
        if (!valid(token)) return
        val store = WidgetStore.get(this)
        val action = store.firstAction()
        if (action == null) { query(token); return }
        if (WidgetRegistry.kind(this, action.widgetId) == null || !action.matches(store.config(action.widgetId))) {
            store.acknowledge(action.operationId)
            handler.post { guard(token) { drain(token) } }
            return
        }
        executingOperationId = action.operationId
        store.error(action.widgetId, "")
        WidgetRenderer.update(this, action.widgetId)
        WidgetScheduler.request(this, "apply", mapOf("uuid" to action.uuid, "operationId" to action.operationId,
            "day" to action.day, "today" to WidgetScheduler.today())) { result ->
            guard(token) {
                result.success { value ->
                    val status = value as? String
                    if (status !in setOf("recorded", "alreadyApplied", "expired", "outside", "archived", "missing")) {
                        if (valid(token)) fail(action.widgetId)
                        return@success
                    }
                    if (executingOperationId == action.operationId) executingOperationId = null
                    store.acknowledge(action.operationId)
                    store.error(action.widgetId, if (status == "expired") "日期变化，请再点一次" else "")
                    store.markDirty()
                    WidgetRenderer.update(this, action.widgetId)
                    if (!valid(token)) return@success
                    query(token, continueQueue = true, savedId = if (status == "recorded" || status == "alreadyApplied") action.widgetId else null)
                }
                result.failure { if (valid(token)) fail(action.widgetId,
                    if ((result as Outcome.Failure).code == "database_locked") "打开应用恢复数据" else "正在核对记录") }
            }
        }
    }

    private fun uncertain() {
        val operation = executingOperationId ?: return
        executingOperationId = null
        val action = WidgetStore.get(this).firstAction()
        if (action?.operationId == operation) {
            WidgetStore.get(this).error(action.widgetId, "待确认")
            WidgetRenderer.update(this, action.widgetId)
        }
    }

    private fun query(token: Int, continueQueue: Boolean = false, savedId: Int? = null) {
        val revision = WidgetScheduler.revision
        val day = WidgetScheduler.today()
        WidgetScheduler.request(this, "query", mapOf("today" to day)) { result ->
            if (!valid(token)) return@request
            guard(token) {
                result.success { data ->
                    val store = WidgetStore.get(this)
                    store.snapshot(data, day)
                    if (WidgetScheduler.revision != revision || WidgetScheduler.today() != day) {
                        store.markDirty(); query(token, continueQueue, savedId); return@success
                    }
                    WidgetRenderer.updateAll(this)
                    if (continueQueue || store.firstAction() != null) drain(token) else finish(false)
                }
                result.failure {
                    if (savedId != null) WidgetStore.get(this).error(savedId, "已记录，等待刷新")
                    else if ((result as Outcome.Failure).code == "database_locked") {
                        WidgetRegistry.ids(this).forEach { WidgetStore.get(this).error(it, "打开应用恢复数据") }
                    }
                    WidgetRenderer.updateAll(this)
                    finish(true)
                }
            }
        }
    }
    private fun fail(id: Int, message: String = "正在核对记录") {
        if (executingOperationId != null) executingOperationId = null
        WidgetStore.get(this).markDirty()
        WidgetStore.get(this).error(id, message)
        WidgetRenderer.updateAll(this)
        finish(true)
    }
    private fun finish(retry: Boolean) {
        if (!working) return
        generation++; working = false; running = false
        val completed = jobs.values.toList(); jobs.clear()
        completed.forEach { jobFinished(it, retry) }
    }
    override fun onStopJob(parameters: JobParameters): Boolean {
        jobs.remove(parameters.jobId)
        if (jobs.isEmpty()) {
            runWidgetWork { uncertain() }
            generation++; working = false; running = false
        }
        return true
    }
    companion object {
        var running = false; private set
        @Volatile var executingOperationId: String? = null
    }
}

class WidgetSystemReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        runWidgetWork {
            WidgetScheduler.ensure(context)
            WidgetRenderer.updateAll(context)
            WidgetScheduler.refresh(context)
        }
    }
}
class WidgetActionReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        runWidgetWork { receive(context, intent) }
    }
    private fun receive(context: Context, intent: Intent) {
        if (intent.action != CHECK) return
        val id = intent.getIntExtra(android.appwidget.AppWidgetManager.EXTRA_APPWIDGET_ID, 0)
        if (WidgetRegistry.kind(context, id) == null) return
        val store = WidgetStore.get(context)
        val config = store.config(id) ?: return
        if (config.nonce != intent.getStringExtra("nonce")) return
        try {
            val accepted = store.enqueue(WidgetAction(UUID.randomUUID().toString(), id, config.uuid, config.nonce, WidgetScheduler.today()))
            store.error(id, if (accepted) "" else "操作过多，请稍后")
            if (accepted) WidgetScheduler.refresh(context)
            WidgetRenderer.update(context, id)
        } catch (failure: java.io.IOException) {
            android.widget.Toast.makeText(context, "暂时无法更新，请稍后查看", android.widget.Toast.LENGTH_SHORT).show()
        }
    }
    companion object { const val CHECK = "top.ke4989.dailytick.widgets.CHECK" }
}
