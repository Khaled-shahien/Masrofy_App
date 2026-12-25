package com.khaledshahien.masrofy

import android.content.Context
import android.content.Intent
import android.content.pm.ShortcutInfo
import android.content.pm.ShortcutManager
import android.graphics.drawable.Icon
import android.os.Build

/**
 * Opening the add sheet from outside the app.
 *
 * MainActivity is exported, so any app can send this action. It only opens an
 * empty form, behind the app lock when one is set; it never carries data.
 */
object QuickAdd {
    // Keep in sync with MethodChannelLauncherQuickAddService.channelName.
    const val CHANNEL = "masrofy/quick_add"

    // Keep in sync with the LauncherQuickAdd enum.
    const val EXPENSE = "expense"
    const val INCOME = "income"

    private const val ACTION = "com.khaledshahien.masrofy.action.QUICK_ADD"
    private const val EXTRA_MODE = "mode"

    fun intent(context: Context, mode: String): Intent =
        Intent(context, MainActivity::class.java)
            .setAction(ACTION)
            .putExtra(EXTRA_MODE, mode)
            // Back to the running app rather than a second copy of it.
            .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP)

    /** The requested mode, or null when [intent] is not such a request. */
    fun modeOf(intent: Intent?): String? {
        // Reopening from recents repeats the intent that first started it.
        val fromRecents =
            intent != null && intent.flags and Intent.FLAG_ACTIVITY_LAUNCHED_FROM_HISTORY != 0
        if (intent?.action != ACTION || fromRecents) {
            return null
        }
        return intent.getStringExtra(EXTRA_MODE)?.takeIf { it == EXPENSE || it == INCOME }
    }

    /**
     * Dynamic rather than static shortcuts: they follow the language chosen in
     * the app, and Android restarts the app for every static one.
     */
    fun setShortcuts(context: Context, items: List<Map<String, String>>) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.N_MR1) {
            return
        }
        val manager = context.getSystemService(ShortcutManager::class.java) ?: return
        manager.dynamicShortcuts =
            items.mapNotNull { item ->
                val mode = item["mode"]
                val label = item["label"]
                if (mode == null || label.isNullOrBlank()) {
                    return@mapNotNull null
                }
                ShortcutInfo.Builder(context, "quick_add_$mode")
                    .setShortLabel(label)
                    .setIcon(
                        Icon.createWithResource(
                            context,
                            if (mode == INCOME) {
                                R.drawable.ic_shortcut_income
                            } else {
                                R.drawable.ic_shortcut_expense
                            },
                        ),
                    )
                    .setIntent(intent(context, mode))
                    .build()
            }
    }
}
