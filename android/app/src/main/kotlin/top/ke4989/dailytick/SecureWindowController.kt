package top.ke4989.dailytick

fun interface SecureWindowHost { fun setSecure(enabled: Boolean) }

/** Accessed only on the Android main thread. Desired policy survives host replacement. */
class SecureWindowController {
    private var host: SecureWindowHost? = null
    private var applied: Boolean? = null
    var desired: Boolean = false
        private set

    fun attach(next: SecureWindowHost): Boolean {
        host = next
        applied = null
        return setEnabled(desired)
    }

    fun detach(previous: SecureWindowHost) {
        if (host === previous) { host = null; applied = null }
    }

    fun setEnabled(enabled: Boolean): Boolean {
        desired = enabled
        val current = host ?: return !enabled
        return try {
            if (applied != enabled) { current.setSecure(enabled); applied = enabled }
            true
        } catch (_: RuntimeException) {
            applied = null
            false
        }
    }
}

object SecureWindows { val controller = SecureWindowController() }
