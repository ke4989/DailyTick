package top.ke4989.dailytick.widgets

object WidgetFields {
    const val NAME = 1
    const val COUNT = 2
    const val TARGET = 4
    const val DESCRIPTION = 8
    const val PROGRESS = 16
    const val PERIOD = 32
    const val HEATMAP = 64
}

enum class WidgetKind(val key: String, val cellsX: Int, val cellsY: Int) {
    COMPACT("1x1", 1, 1), HORIZONTAL("2x1", 2, 1), TALL("1x2", 1, 2),
    SQUARE("2x2", 2, 2), WIDE("4x2", 4, 2);

    fun allowedFields(height: Int): Int = when (this) {
        SQUARE -> WidgetFields.DESCRIPTION or WidgetFields.PERIOD
        WIDE -> WidgetFields.PERIOD or WidgetFields.HEATMAP
        else -> 0
    }

    fun defaultFields(height: Int) = when (this) {
        SQUARE -> WidgetFields.PERIOD
        WIDE -> WidgetFields.HEATMAP
        else -> 0
    }

    /** Masks saved before period/heatmap existed still show the current defaults. */
    fun displayFields(saved: Int): Int {
        return migrateFields(saved) and allowedFields(0)
    }

    fun migrateFields(saved: Int): Int {
        val modern = WidgetFields.DESCRIPTION or WidgetFields.PERIOD or WidgetFields.HEATMAP
        val legacy = WidgetFields.NAME or WidgetFields.COUNT or WidgetFields.TARGET or WidgetFields.PROGRESS
        return if (saved and modern == 0 && saved and legacy != 0) defaultFields(0) else saved
    }

    companion object {
        fun forSpace(width: Int, height: Int): WidgetKind = when {
            width < 100 && height < 100 -> COMPACT
            height < 100 -> HORIZONTAL
            width < 100 -> TALL
            width < 240 -> SQUARE
            else -> WIDE
        }
    }
}

/** Pure state transitions used by the AtomicFile store and ordinary JVM tests. */
data class WidgetBindings(
    val configs: Map<Int, WidgetConfig> = emptyMap(),
    val queue: List<WidgetAction> = emptyList(),
) {
    fun save(config: WidgetConfig) = copy(configs = configs + (config.id to config))
    fun enqueue(action: WidgetAction): WidgetBindings? = if (queue.size >= 256) null else copy(queue = queue + action)
    fun acknowledge(operationId: String) = copy(queue = queue.filter { it.operationId != operationId })
    fun remove(ids: Set<Int>) = copy(configs = configs - ids, queue = queue.filter { it.widgetId !in ids })
    fun restore(mapping: Map<Int, Int>, nonce: () -> String): WidgetBindings {
        val restored = mapping.mapNotNull { (old, new) -> configs[old]?.copy(id = new, nonce = nonce()) }.associateBy { it.id }
        return remove(mapping.keys).let { it.copy(configs = it.configs + restored) }
    }
}

data class WidgetConfig(val id: Int, val uuid: String, val fields: Int, val nonce: String)

data class WidgetAction(val operationId: String, val widgetId: Int, val uuid: String,
                        val nonce: String, val day: String) {
    fun matches(config: WidgetConfig?) = config != null && config.id == widgetId &&
        config.uuid == uuid && config.nonce == nonce
}

fun widgetStatus(configured: Boolean, error: String, executing: Boolean, pending: Boolean, fresh: Boolean, habitStatus: String) = when {
    !configured -> "点击选择"
    error.isNotEmpty() -> error
    executing -> "正在记录"
    pending -> "已接收"
    !fresh -> "等待更新"
    habitStatus == "archived" -> "已归档"
    habitStatus == "beforeStart" -> "尚未开始"
    habitStatus == "afterEnd" -> "已结束"
    habitStatus == "missing" -> "习惯不存在"
    else -> ""
}
