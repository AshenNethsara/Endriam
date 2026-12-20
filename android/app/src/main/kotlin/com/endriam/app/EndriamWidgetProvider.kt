package com.endriam.app

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.Context
import android.content.Intent
import android.widget.RemoteViews

/**
 * Discreet Android Home-Screen Widget for Endriam.
 * Never reveals any habit name or recovery details on the lock/home screen.
 */
class EndriamWidgetProvider : AppWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray
    ) {
        val prefs = context.getSharedPreferences(MainActivity.WIDGET_PREFS, Context.MODE_PRIVATE)
        val summary = prefs.getString(MainActivity.KEY_WIDGET_SUMMARY, "Today: Ready") ?: "Today: Ready"
        val streak = prefs.getString(MainActivity.KEY_WIDGET_STREAK, "Streak: 0d") ?: "Streak: 0d"

        val launchIntent = Intent(context, MainActivity::class.java)
        val pendingIntent = PendingIntent.getActivity(
            context,
            0,
            launchIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        for (appWidgetId in appWidgetIds) {
            val views = RemoteViews(context.packageName, R.layout.endriam_widget)
            views.setTextViewText(R.id.widget_summary, summary)
            views.setTextViewText(R.id.widget_streak, streak)
            views.setOnClickPendingIntent(R.id.widget_root, pendingIntent)
            appWidgetManager.updateAppWidget(appWidgetId, views)
        }
    }
}
