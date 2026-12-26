package com.do7a.hub

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.widget.RemoteViews

class Do7aHubWidgetProvider : AppWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray
    ) {
        for (appWidgetId in appWidgetIds) {
            updateWidgetInstance(context, appWidgetManager, appWidgetId)
        }
    }

    companion object {
        const val PREFS_NAME = "do7a_saf_prefs"
        const val KEY_TITLE = "widget_title"
        const val KEY_STREAK = "widget_streak"
        const val KEY_TODAY_PCT = "widget_today_pct"
        const val KEY_NET = "widget_net"
        const val KEY_UPDATED = "widget_updated"

        fun updateAllWidgets(context: Context) {
            val manager = AppWidgetManager.getInstance(context)
            val ids = manager.getAppWidgetIds(
                ComponentName(context, Do7aHubWidgetProvider::class.java)
            )
            for (id in ids) {
                updateWidgetInstance(context, manager, id)
            }
        }

        private fun updateWidgetInstance(
            context: Context,
            appWidgetManager: AppWidgetManager,
            appWidgetId: Int
        ) {
            val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            val title = prefs.getString(KEY_TITLE, "Do7a Hub") ?: "Do7a Hub"
            val streak = prefs.getInt(KEY_STREAK, 0)
            val todayPct = prefs.getInt(KEY_TODAY_PCT, 0)
            val net = prefs.getString(KEY_NET, "••••") ?: "••••"
            val updated = prefs.getString(KEY_UPDATED, "--:--") ?: "--:--"

            val views = RemoteViews(context.packageName, R.layout.do7a_hub_widget)
            views.setTextViewText(R.id.widget_title, title)
            views.setTextViewText(R.id.widget_today_pct, "$todayPct%")
            views.setTextViewText(R.id.widget_streak, "${streak}d")
            views.setTextViewText(R.id.widget_net, net)
            views.setTextViewText(R.id.widget_updated, updated)

            val launchIntent = Intent(context, MainActivity::class.java).apply {
                flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
            }
            val pendingIntent = PendingIntent.getActivity(
                context,
                0,
                launchIntent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )
            views.setOnClickPendingIntent(R.id.widget_root, pendingIntent)

            appWidgetManager.updateAppWidget(appWidgetId, views)
        }
    }
}
