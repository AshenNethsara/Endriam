package com.endriam.app

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent

/**
 * Triggered immediately by Android when Endriam finishes updating itself
 * (even if the user taps "Done" instead of "Open"). Deletes all leftover
 * `endriam_update*.apk` files from app cache to free storage right away.
 */
class UpdateCleanupReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent?) {
        if (intent?.action != Intent.ACTION_MY_PACKAGE_REPLACED) return
        try {
            context.cacheDir?.listFiles()?.forEach { file ->
                val lower = file.name.lowercase()
                if (file.isFile && lower.startsWith("endriam_update") && lower.endsWith(".apk")) {
                    file.delete()
                }
            }
            context.getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
                .edit()
                .remove("flutter.endriam_pending_apk_update_v1")
                .apply()
        } catch (_: Exception) {
            // Best-effort cleanup; Dart startup cleanup acts as a second safety net.
        }
    }
}
