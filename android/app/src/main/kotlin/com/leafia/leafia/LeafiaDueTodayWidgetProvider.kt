package com.leafia.leafia

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.widget.RemoteViews

/**
 * Glanceable Leafwise Botanical Android home-screen widget showing today's
 * due plant care count, next task summary, and one-tap deep-link to `/today`.
 */
class LeafiaDueTodayWidgetProvider : AppWidgetProvider() {

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray
    ) {
        for (appWidgetId in appWidgetIds) {
            updateWidget(context, appWidgetManager, appWidgetId)
        }
    }

    companion object {
        const val PREFS_NAME = "leafia_home_widget_prefs"
        const val EXTRA_WIDGET_ROUTE = "leafia_widget_route"
        const val DEFAULT_ROUTE = "/today"

        private const val KEY_DUE_COUNT = "due_count"
        private const val KEY_OVERDUE_COUNT = "overdue_count"
        private const val KEY_COMPLETED_COUNT = "completed_today_count"
        private const val KEY_TOTAL_COUNT = "total_today_count"
        private const val KEY_BADGE = "badge_label"
        private const val KEY_HEADLINE = "headline"
        private const val KEY_SUBTITLE = "subtitle"
        private const val KEY_PROGRESS = "progress_label"

        fun saveAndRefresh(context: Context, payload: Map<*, *>) {
            val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            val dueCount = (payload["dueCount"] as? Number)?.toInt() ?: 0
            val overdueCount = (payload["overdueCount"] as? Number)?.toInt() ?: 0
            val completedCount = (payload["completedTodayCount"] as? Number)?.toInt() ?: 0
            val totalCount = (payload["totalTodayCount"] as? Number)?.toInt() ?: 0
            val badgeLabel = (payload["badgeLabel"] as? String)
                ?.takeIf { it.isNotBlank() }
                ?: if (dueCount > 0) "$dueCount due" else "All done"
            val headline = (payload["headline"] as? String)
                ?.takeIf { it.isNotBlank() }
                ?: "All caught up!"
            val subtitle = (payload["subtitle"] as? String)
                ?.takeIf { it.isNotBlank() }
                ?: "Tap to open Leafia Today"
            val progressLabel = (payload["progressLabel"] as? String)
                ?.takeIf { it.isNotBlank() }
                ?: "$completedCount of $totalCount tasks done"

            prefs.edit()
                .putInt(KEY_DUE_COUNT, dueCount)
                .putInt(KEY_OVERDUE_COUNT, overdueCount)
                .putInt(KEY_COMPLETED_COUNT, completedCount)
                .putInt(KEY_TOTAL_COUNT, totalCount)
                .putString(KEY_BADGE, badgeLabel)
                .putString(KEY_HEADLINE, headline)
                .putString(KEY_SUBTITLE, subtitle)
                .putString(KEY_PROGRESS, progressLabel)
                .apply()

            refreshAllWidgets(context)
        }

        fun refreshAllWidgets(context: Context) {
            val appWidgetManager = AppWidgetManager.getInstance(context)
            val component = ComponentName(context, LeafiaDueTodayWidgetProvider::class.java)
            val ids = appWidgetManager.getAppWidgetIds(component)
            if (ids.isEmpty()) return
            for (id in ids) {
                updateWidget(context, appWidgetManager, id)
            }
        }

        private fun updateWidget(
            context: Context,
            appWidgetManager: AppWidgetManager,
            appWidgetId: Int
        ) {
            val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            val badge = prefs.getString(KEY_BADGE, "0 due") ?: "0 due"
            val headline = prefs.getString(KEY_HEADLINE, "Your conservatory is quiet")
                ?: "Your conservatory is quiet"
            val subtitle = prefs.getString(KEY_SUBTITLE, "Tap to open Leafia Today")
                ?: "Tap to open Leafia Today"
            val progress = prefs.getString(KEY_PROGRESS, "Offline · Local care tracker")
                ?: "Offline · Local care tracker"

            val views = RemoteViews(context.packageName, R.layout.widget_due_today).apply {
                setTextViewText(R.id.widget_due_today_badge, badge)
                setTextViewText(R.id.widget_due_today_headline, headline)
                setTextViewText(R.id.widget_due_today_subtitle, subtitle)
                setTextViewText(R.id.widget_due_today_progress, progress)
            }

            val launchIntent = Intent(context, MainActivity::class.java).apply {
                flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
                putExtra(EXTRA_WIDGET_ROUTE, DEFAULT_ROUTE)
            }
            val pendingIntent = PendingIntent.getActivity(
                context,
                appWidgetId,
                launchIntent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )
            views.setOnClickPendingIntent(R.id.widget_due_today_root, pendingIntent)

            appWidgetManager.updateAppWidget(appWidgetId, views)
        }
    }
}
