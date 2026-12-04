package top.ke4989.dailytick.widgets

import android.content.Context
import android.util.AtomicFile
import android.util.Base64
import org.json.JSONArray
import org.json.JSONObject
import java.io.File
import java.io.FileNotFoundException
import java.util.UUID

data class WidgetPresentation(val config: WidgetConfig?, val habit: JSONObject?, val day: String, val pending: Boolean, val executing: Boolean, val error: String)

/** Device-local state is deliberately outside Android and habit-data backups. */
class WidgetStore private constructor(context: Context) {
    private val file = AtomicFile(File(context.noBackupFilesDir, "widgets-state.json"))
    private fun read(): JSONObject {
        val state = try {
            JSONObject(file.openRead().bufferedReader().use { it.readText() })
        } catch (_: FileNotFoundException) { return JSONObject() }
        if (state.has("snapshot")) {
            // Migrate the old plaintext display cache atomically on its first access.
            write(state)
        } else if (state.has("sealedSnapshot")) {
            try {
                val clear = WidgetSnapshotCipher.decrypt(Base64.decode(state.getString("sealedSnapshot"), Base64.NO_WRAP))
                state.put("snapshot", JSONArray(String(clear, Charsets.UTF_8)))
            } catch (_: java.security.GeneralSecurityException) {
                state.put("day", "") // Cache is disposable; keep every queued operation and binding.
            } catch (_: IllegalStateException) {
                state.put("day", "")
            } catch (_: IllegalArgumentException) {
                state.put("day", "")
            }
        }
        return state
    }
    private fun write(state: JSONObject) {
        val stored = JSONObject(state.toString())
        if (stored.has("snapshot")) {
            val encrypted = try {
                WidgetSnapshotCipher.encrypt(stored.getJSONArray("snapshot").toString().toByteArray(Charsets.UTF_8))
            } catch (failure: java.security.GeneralSecurityException) {
                throw java.io.IOException("Widget cache key unavailable", failure)
            }
            stored.remove("snapshot")
            stored.put("sealedSnapshot", Base64.encodeToString(encrypted, Base64.NO_WRAP))
        }
        val stream = file.startWrite()
        try {
            stream.write(stored.toString().toByteArray(Charsets.UTF_8))
            file.finishWrite(stream)
        } catch (failure: Exception) { file.failWrite(stream); throw failure }
    }
    private fun bindings(state: JSONObject): WidgetBindings {
        val configs = state.optJSONObject("configs") ?: JSONObject()
        val queue = state.optJSONArray("queue") ?: JSONArray()
        return WidgetBindings(configs.keys().asSequence().associate { key ->
            val value = configs.getJSONObject(key)
            key.toInt() to WidgetConfig(key.toInt(), value.getString("uuid"), value.getInt("fields"), value.getString("nonce"))
        }, (0 until queue.length()).map { index ->
            val value = queue.getJSONObject(index)
            WidgetAction(value.getString("operationId"), value.getInt("widgetId"), value.getString("uuid"), value.getString("nonce"), value.getString("day"))
        })
    }
    private fun withBindings(state: JSONObject, bindings: WidgetBindings): JSONObject {
        val configs = JSONObject()
        bindings.configs.forEach { (id, config) -> configs.put(id.toString(), JSONObject().put("uuid", config.uuid).put("fields", config.fields).put("nonce", config.nonce)) }
        val queue = JSONArray()
        bindings.queue.forEach { action -> queue.put(JSONObject().put("operationId", action.operationId).put("widgetId", action.widgetId)
            .put("uuid", action.uuid).put("nonce", action.nonce).put("day", action.day)) }
        return state.put("configs", configs).put("queue", queue)
    }
    @Synchronized fun protectCache() { read() }
    @Synchronized fun config(id: Int): WidgetConfig? = bindings(read()).configs[id]
    @Synchronized fun save(config: WidgetConfig) {
        val state = read()
        val errors = state.optJSONObject("errors") ?: JSONObject()
        errors.remove(config.id.toString()); state.put("errors", errors)
        write(withBindings(state, bindings(state).save(config)))
    }
    @Synchronized fun remove(ids: Set<Int>) {
        val state = read()
        val errors = state.optJSONObject("errors") ?: JSONObject()
        ids.forEach { errors.remove(it.toString()) }; state.put("errors", errors)
        write(withBindings(state, bindings(state).remove(ids)))
    }
    @Synchronized fun restore(oldIds: IntArray, newIds: IntArray) {
        val state = read()
        val errors = state.optJSONObject("errors") ?: JSONObject()
        (oldIds.toList() + newIds.toList()).forEach { errors.remove(it.toString()) }; state.put("errors", errors)
        val restored = bindings(state).restore(oldIds.zip(newIds).toMap()) { UUID.randomUUID().toString() }
        write(withBindings(state, restored))
    }
    @Synchronized fun prune(live: Set<Int>) {
        val stale = bindings(read()).configs.keys - live
        if (stale.isNotEmpty()) remove(stale)
    }
    @Synchronized fun enqueue(action: WidgetAction): Boolean {
        val state = read()
        val next = bindings(state).enqueue(action) ?: return false
        write(withBindings(state, next)); return true
    }
    @Synchronized fun firstAction(): WidgetAction? = bindings(read()).queue.firstOrNull()
    @Synchronized fun acknowledge(operationId: String) {
        val state = read()
        write(withBindings(state, bindings(state).acknowledge(operationId)))
    }
    @Synchronized fun snapshot(data: Any?, day: String) {
        val state = read()
        val bound = bindings(state).configs.values.map { it.uuid }.toSet()
        val rows = JSONArray(data as List<*>)
        val needed = JSONArray()
        for (index in 0 until rows.length()) {
            val row = rows.getJSONObject(index)
            if (row.optString("uuid") in bound) needed.put(row)
        }
        state.put("snapshot", needed).put("day", day)
        val errors = state.optJSONObject("errors") ?: JSONObject()
        errors.keys().asSequence().toList().filter { errors.optString(it) in setOf("已记录，等待刷新", "等待系统安排更新") }.forEach { errors.remove(it) }
        state.put("errors", errors); write(state)
    }
    @Synchronized fun presentation(id: Int): WidgetPresentation {
        val state = read()
        val bindings = bindings(state)
        val config = bindings.configs[id]
        val items = state.optJSONArray("snapshot") ?: JSONArray()
        val habit = (0 until items.length()).asSequence().map { items.getJSONObject(it) }.firstOrNull { it.optString("uuid") == config?.uuid }
        val queued = bindings.queue.filter { it.widgetId == id }
        val executing = queued.any { it.operationId == WidgetJobService.executingOperationId }
        return WidgetPresentation(config, habit, state.optString("day"), queued.isNotEmpty(), executing, state.optJSONObject("errors")?.optString(id.toString()) ?: "")
    }
    @Synchronized fun markDirty() { val state = read(); state.put("day", ""); write(state) }
    @Synchronized fun error(id: Int, message: String) {
        val state = read()
        val errors = state.optJSONObject("errors") ?: JSONObject()
        if (message.isEmpty()) errors.remove(id.toString()) else errors.put(id.toString(), message)
        state.put("errors", errors); write(state)
    }
    companion object {
        @Volatile private var instance: WidgetStore? = null
        fun get(context: Context): WidgetStore = instance ?: synchronized(this) {
            instance ?: WidgetStore(context.applicationContext).also { instance = it }
        }
    }
}
