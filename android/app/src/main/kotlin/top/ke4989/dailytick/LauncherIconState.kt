package top.ke4989.dailytick

enum class LauncherIcon(val id: String, val alias: String, val defaultEnabled: Boolean) {
    CALENDAR("calendar", "LauncherCalendar", false),
    TICK("tick", "LauncherTick", true)
}

interface LauncherIconBackend {
    var initialized: Boolean
    fun states(): Map<LauncherIcon, Int>
    fun setState(icon: LauncherIcon, state: Int)
    fun setStates(states: Map<LauncherIcon, Int>)
}

/** PackageManager is the choice store. The initialized marker only detects data
 * clearing on older Android, whose component overrides can survive clear-data. */
class LauncherIconState(private val backend: LauncherIconBackend, private val atomic: Boolean) {
    companion object {
        const val DEFAULT = 0
        const val ENABLED = 1
        const val DISABLED = 2
    }

    private fun active(states: Map<LauncherIcon, Int>): List<LauncherIcon> =
        LauncherIcon.entries.filter { icon ->
            states.getValue(icon) == ENABLED ||
                (states.getValue(icon) == DEFAULT && icon.defaultEnabled)
        }

    private fun desired(icon: LauncherIcon) =
        LauncherIcon.entries.associateWith { if (it == icon) ENABLED else DISABLED }

    private fun apply(states: Map<LauncherIcon, Int>) {
        if (atomic) {
            backend.setStates(states)
        } else {
            // Keep at least one working launcher while moving between aliases.
            val enabled = active(states)
            states.entries.sortedBy { if (it.key in enabled) 0 else 1 }
                .forEach { backend.setState(it.key, it.value) }
        }
    }

    fun initialize(): LauncherIcon {
        if (!backend.initialized) {
            select(LauncherIcon.TICK)
            backend.initialized = true
        }
        return read()
    }

    fun read(): LauncherIcon {
        val current = active(backend.states()).singleOrNull()
        return current ?: select(LauncherIcon.TICK)
    }

    fun select(icon: LauncherIcon): LauncherIcon {
        val before = backend.states()
        val previous = active(before).singleOrNull()
        // Explicit component overrides also preserve the selected default icon
        // if a later APK changes its manifest defaults.
        if (previous == icon && before == desired(icon)) return icon
        try {
            apply(desired(icon))
            check(active(backend.states()) == listOf(icon)) { "Launcher state did not change" }
        } catch (failure: RuntimeException) {
            // Restore a known working singleton; never restore an already broken
            // zero-entry/multiple-entry configuration after a failed repair.
            val restore = if (previous != null) before else desired(LauncherIcon.TICK)
            try {
                apply(restore)
                check(active(backend.states()).singleOrNull() == (previous ?: LauncherIcon.TICK))
            } catch (rollback: RuntimeException) {
                failure.addSuppressed(rollback)
            }
            throw failure
        }
        return icon
    }
}
