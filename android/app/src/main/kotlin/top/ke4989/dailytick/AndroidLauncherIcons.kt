package top.ke4989.dailytick

import android.content.ComponentName
import android.content.Context
import android.content.pm.PackageManager
import android.os.Build

class AndroidLauncherIcons(context: Context) : LauncherIconBackend {
    private val packageName = context.packageName
    private val manager = context.packageManager
    private val preferences = context.getSharedPreferences("launcher-icon", Context.MODE_PRIVATE)
    private val controller = LauncherIconState(this, Build.VERSION.SDK_INT >= 33)

    override var initialized: Boolean
        get() = preferences.getBoolean("initialized", false)
        set(value) {
            check(preferences.edit().putBoolean("initialized", value).commit()) {
                "Cannot persist launcher initialization"
            }
        }

    private fun component(icon: LauncherIcon) = ComponentName(packageName, "$packageName.${icon.alias}")

    override fun states() = LauncherIcon.entries.associateWith {
        manager.getComponentEnabledSetting(component(it))
    }

    override fun setState(icon: LauncherIcon, state: Int) {
        manager.setComponentEnabledSetting(component(icon), state, PackageManager.DONT_KILL_APP)
    }

    override fun setStates(states: Map<LauncherIcon, Int>) {
        check(Build.VERSION.SDK_INT >= 33)
        manager.setComponentEnabledSettings(states.map { (icon, state) ->
            PackageManager.ComponentEnabledSetting(component(icon), state, PackageManager.DONT_KILL_APP)
        })
    }

    fun initialize() = controller.initialize()
    fun select(id: String): LauncherIcon {
        val icon = requireNotNull(LauncherIcon.entries.firstOrNull { it.id == id }) { "Unknown launcher icon" }
        controller.initialize()
        return controller.select(icon)
    }
}
