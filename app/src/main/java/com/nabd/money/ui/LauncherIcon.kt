package com.nabd.money.ui

import android.content.ComponentName
import android.content.Context
import android.content.pm.PackageManager
import android.os.Build
import com.nabd.money.R

internal enum class LauncherIcon(val suffix: String, val label: String, val background: Int) {
    ORIGINAL("", "خلفية جيبك الأصلية", R.color.nabd_icon_bg),
    OCEAN("Ocean", "أزرق محيطي", R.color.launcher_ocean),
    SLATE("Slate", "رمادي أردوازي", R.color.launcher_slate),
    PLUM("Plum", "بنفسجي برقوقي", R.color.launcher_plum),
    COPPER("Copper", "نحاسي", R.color.launcher_copper),
    OLIVE("Olive", "أخضر زيتوني", R.color.launcher_olive),
    MIDNIGHT("Midnight", "أزرق ليلي", R.color.launcher_midnight);

    private fun component(context: Context) =
        ComponentName(context.packageName, "${context.packageName}.GeebakLauncher$suffix")

    fun apply(context: Context) {
        val pm = context.packageManager
        val flags = PackageManager.DONT_KILL_APP
        val changes = (listOf(this) + entries.filterNot { it == this }).map { icon ->
            val enabled = if (icon == this) PackageManager.COMPONENT_ENABLED_STATE_ENABLED
                else PackageManager.COMPONENT_ENABLED_STATE_DISABLED
            Triple(icon.component(context), enabled, flags)
        }
        if (Build.VERSION.SDK_INT >= 33) {
            pm.setComponentEnabledSettings(changes.map { (component, state, flag) ->
                PackageManager.ComponentEnabledSetting(component, state, flag)
            })
        } else {
            changes.forEach { (component, state, flag) -> pm.setComponentEnabledSetting(component, state, flag) }
        }
    }

    companion object {
        fun current(context: Context): LauncherIcon = entries.firstOrNull {
            context.packageManager.getComponentEnabledSetting(it.component(context)) ==
                PackageManager.COMPONENT_ENABLED_STATE_ENABLED
        } ?: ORIGINAL
    }
}
