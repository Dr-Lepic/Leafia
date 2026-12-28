package com.leafia.leafia

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.widget.RemoteViews

/**
 * Shared coordinator and 5 additional Leafwise Botanical Android home-screen
 * widgets:
 * - [LeafiaPropagationWidgetProvider] (4x2 Propagation Station Pulse)
 * - [LeafiaSpotlightPlantWidgetProvider] (2x2 Spotlight Plant Card)
 * - [LeafiaCompactDueWidgetProvider] (2x2 Compact Due Counter)
 * - [LeafiaQuickToolsWidgetProvider] (4x1 Quick-Tools Launcher)
 * - [LeafiaDaylightWidgetProvider] (4x1 Daylight & Weather Strip)
 */
object LeafiaWidgetCoordinator {
    const val KEY_PROP_BADGE = "prop_badge"
    const val KEY_PROP_HEADLINE = "prop_headline"
    const val KEY_PROP_SUBTITLE = "prop_subtitle"
    const val KEY_PROP_FOOTER = "prop_footer"

    const val KEY_SPOTLIGHT_STATUS = "spotlight_status"
    const val KEY_SPOTLIGHT_NAME = "spotlight_name"
    const val KEY_SPOTLIGHT_SPECIES = "spotlight_species"
    const val KEY_SPOTLIGHT_COUNTDOWN = "spotlight_countdown"
    const val KEY_SPOTLIGHT_ROUTE = "spotlight_route"

    const val KEY_COMPACT_COUNT = "compact_due_count"
    const val KEY_COMPACT_LABEL = "compact_due_label"
    const val KEY_COMPACT_PROGRESS = "compact_due_progress"

    const val KEY_DAYLIGHT_WINDOW = "daylight_window"
    const val KEY_DAYLIGHT_WEATHER = "daylight_weather"
    const val KEY_DAYLIGHT_RHYTHM = "daylight_rhythm"

    fun buildRoutePendingIntent(
        context: Context,
        requestCode: Int,
        route: String
    ): PendingIntent {
        val intent = Intent(context, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
            putExtra(LeafiaDueTodayWidgetProvider.EXTRA_WIDGET_ROUTE, route)
        }
        return PendingIntent.getActivity(
            context,
            requestCode,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
    }

    fun saveBundleAndRefreshAll(context: Context, bundle: Map<*, *>) {
        val dueToday = bundle["dueToday"] as? Map<*, *>
        if (dueToday != null) {
            LeafiaDueTodayWidgetProvider.saveAndRefresh(context, dueToday)
        }

        val prefs = context.getSharedPreferences(
            LeafiaDueTodayWidgetProvider.PREFS_NAME,
            Context.MODE_PRIVATE
        )
        val editor = prefs.edit()

        if (dueToday != null) {
            val dueCount = (dueToday["dueCount"] as? Number)?.toInt() ?: 0
            val completed = (dueToday["completedTodayCount"] as? Number)?.toInt() ?: 0
            val total = (dueToday["totalTodayCount"] as? Number)?.toInt() ?: 0
            editor
                .putString(KEY_COMPACT_COUNT, if (dueCount > 0) "$dueCount" else "✓")
                .putString(KEY_COMPACT_LABEL, if (dueCount > 0) "Due Today" else "All Done")
                .putString(KEY_COMPACT_PROGRESS, "$completed/$total today")
        }

        val propagation = bundle["propagation"] as? Map<*, *>
        if (propagation != null) {
            editor
                .putString(KEY_PROP_BADGE, propagation["badgeLabel"] as? String ?: "0 active")
                .putString(
                    KEY_PROP_HEADLINE,
                    propagation["headline"] as? String ?: "No active cuttings yet"
                )
                .putString(
                    KEY_PROP_SUBTITLE,
                    propagation["subtitle"] as? String ?: "Tap to open Propagation Station"
                )
                .putString(
                    KEY_PROP_FOOTER,
                    propagation["footerLabel"] as? String ?: "Water tubes · Moss · Perlite"
                )
        }

        val spotlight = bundle["spotlight"] as? Map<*, *>
        if (spotlight != null) {
            editor
                .putString(
                    KEY_SPOTLIGHT_STATUS,
                    spotlight["statusLabel"] as? String ?: "Spotlight"
                )
                .putString(
                    KEY_SPOTLIGHT_NAME,
                    spotlight["plantName"] as? String ?: "Add a Plant"
                )
                .putString(
                    KEY_SPOTLIGHT_SPECIES,
                    spotlight["subtitle"] as? String ?: "Tap to open My Plants"
                )
                .putString(
                    KEY_SPOTLIGHT_COUNTDOWN,
                    spotlight["countdownLabel"] as? String ?: "No schedule"
                )
                .putString(
                    KEY_SPOTLIGHT_ROUTE,
                    spotlight["route"] as? String ?: "/plants"
                )
        }

        val daylight = bundle["daylight"] as? Map<*, *>
        if (daylight != null) {
            editor
                .putString(
                    KEY_DAYLIGHT_WINDOW,
                    daylight["daylightWindow"] as? String ?: "06:00 – 18:00 Daylight"
                )
                .putString(
                    KEY_DAYLIGHT_WEATHER,
                    daylight["weatherLine"] as? String ?: "22°C · 64% humidity"
                )
                .putString(
                    KEY_DAYLIGHT_RHYTHM,
                    daylight["rhythmLabel"] as? String ?: "Spring–Fall"
                )
        }

        editor.apply()

        LeafiaPropagationWidgetProvider.refreshAll(context)
        LeafiaSpotlightPlantWidgetProvider.refreshAll(context)
        LeafiaCompactDueWidgetProvider.refreshAll(context)
        LeafiaQuickToolsWidgetProvider.refreshAll(context)
        LeafiaDaylightWidgetProvider.refreshAll(context)
    }
}

class LeafiaPropagationWidgetProvider : AppWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray
    ) {
        for (id in appWidgetIds) {
            updateWidget(context, appWidgetManager, id)
        }
    }

    companion object {
        fun refreshAll(context: Context) {
            val manager = AppWidgetManager.getInstance(context)
            val ids = manager.getAppWidgetIds(
                ComponentName(context, LeafiaPropagationWidgetProvider::class.java)
            )
            for (id in ids) {
                updateWidget(context, manager, id)
            }
        }

        private fun updateWidget(
            context: Context,
            manager: AppWidgetManager,
            appWidgetId: Int
        ) {
            val prefs = context.getSharedPreferences(
                LeafiaDueTodayWidgetProvider.PREFS_NAME,
                Context.MODE_PRIVATE
            )
            val views = RemoteViews(context.packageName, R.layout.widget_propagation_pulse).apply {
                setTextViewText(
                    R.id.widget_propagation_badge,
                    prefs.getString(LeafiaWidgetCoordinator.KEY_PROP_BADGE, "0 active")
                )
                setTextViewText(
                    R.id.widget_propagation_headline,
                    prefs.getString(
                        LeafiaWidgetCoordinator.KEY_PROP_HEADLINE,
                        "No active cuttings yet"
                    )
                )
                setTextViewText(
                    R.id.widget_propagation_subtitle,
                    prefs.getString(
                        LeafiaWidgetCoordinator.KEY_PROP_SUBTITLE,
                        "Tap to open Propagation Station"
                    )
                )
                setTextViewText(
                    R.id.widget_propagation_footer,
                    prefs.getString(
                        LeafiaWidgetCoordinator.KEY_PROP_FOOTER,
                        "Water tubes · Moss · Perlite"
                    )
                )
                setOnClickPendingIntent(
                    R.id.widget_propagation_root,
                    LeafiaWidgetCoordinator.buildRoutePendingIntent(
                        context,
                        2000 + appWidgetId,
                        "/propagate"
                    )
                )
            }
            manager.updateAppWidget(appWidgetId, views)
        }
    }
}

class LeafiaSpotlightPlantWidgetProvider : AppWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray
    ) {
        for (id in appWidgetIds) {
            updateWidget(context, appWidgetManager, id)
        }
    }

    companion object {
        fun refreshAll(context: Context) {
            val manager = AppWidgetManager.getInstance(context)
            val ids = manager.getAppWidgetIds(
                ComponentName(context, LeafiaSpotlightPlantWidgetProvider::class.java)
            )
            for (id in ids) {
                updateWidget(context, manager, id)
            }
        }

        private fun updateWidget(
            context: Context,
            manager: AppWidgetManager,
            appWidgetId: Int
        ) {
            val prefs = context.getSharedPreferences(
                LeafiaDueTodayWidgetProvider.PREFS_NAME,
                Context.MODE_PRIVATE
            )
            val route = prefs.getString(
                LeafiaWidgetCoordinator.KEY_SPOTLIGHT_ROUTE,
                "/plants"
            ) ?: "/plants"

            val views = RemoteViews(context.packageName, R.layout.widget_spotlight_plant).apply {
                setTextViewText(
                    R.id.widget_spotlight_status,
                    prefs.getString(LeafiaWidgetCoordinator.KEY_SPOTLIGHT_STATUS, "Spotlight")
                )
                setTextViewText(
                    R.id.widget_spotlight_name,
                    prefs.getString(LeafiaWidgetCoordinator.KEY_SPOTLIGHT_NAME, "Add a Plant")
                )
                setTextViewText(
                    R.id.widget_spotlight_species,
                    prefs.getString(
                        LeafiaWidgetCoordinator.KEY_SPOTLIGHT_SPECIES,
                        "Tap to open My Plants"
                    )
                )
                setTextViewText(
                    R.id.widget_spotlight_countdown,
                    prefs.getString(
                        LeafiaWidgetCoordinator.KEY_SPOTLIGHT_COUNTDOWN,
                        "No schedule"
                    )
                )
                setOnClickPendingIntent(
                    R.id.widget_spotlight_root,
                    LeafiaWidgetCoordinator.buildRoutePendingIntent(
                        context,
                        3000 + appWidgetId,
                        route
                    )
                )
            }
            manager.updateAppWidget(appWidgetId, views)
        }
    }
}

class LeafiaCompactDueWidgetProvider : AppWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray
    ) {
        for (id in appWidgetIds) {
            updateWidget(context, appWidgetManager, id)
        }
    }

    companion object {
        fun refreshAll(context: Context) {
            val manager = AppWidgetManager.getInstance(context)
            val ids = manager.getAppWidgetIds(
                ComponentName(context, LeafiaCompactDueWidgetProvider::class.java)
            )
            for (id in ids) {
                updateWidget(context, manager, id)
            }
        }

        private fun updateWidget(
            context: Context,
            manager: AppWidgetManager,
            appWidgetId: Int
        ) {
            val prefs = context.getSharedPreferences(
                LeafiaDueTodayWidgetProvider.PREFS_NAME,
                Context.MODE_PRIVATE
            )
            val views = RemoteViews(context.packageName, R.layout.widget_compact_due).apply {
                setTextViewText(
                    R.id.widget_compact_due_count,
                    prefs.getString(LeafiaWidgetCoordinator.KEY_COMPACT_COUNT, "✓")
                )
                setTextViewText(
                    R.id.widget_compact_due_label,
                    prefs.getString(LeafiaWidgetCoordinator.KEY_COMPACT_LABEL, "All Done")
                )
                setTextViewText(
                    R.id.widget_compact_due_progress,
                    prefs.getString(LeafiaWidgetCoordinator.KEY_COMPACT_PROGRESS, "0/0 today")
                )
                setOnClickPendingIntent(
                    R.id.widget_compact_due_root,
                    LeafiaWidgetCoordinator.buildRoutePendingIntent(
                        context,
                        4000 + appWidgetId,
                        "/today"
                    )
                )
            }
            manager.updateAppWidget(appWidgetId, views)
        }
    }
}

class LeafiaQuickToolsWidgetProvider : AppWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray
    ) {
        for (id in appWidgetIds) {
            updateWidget(context, appWidgetManager, id)
        }
    }

    companion object {
        fun refreshAll(context: Context) {
            val manager = AppWidgetManager.getInstance(context)
            val ids = manager.getAppWidgetIds(
                ComponentName(context, LeafiaQuickToolsWidgetProvider::class.java)
            )
            for (id in ids) {
                updateWidget(context, manager, id)
            }
        }

        private fun updateWidget(
            context: Context,
            manager: AppWidgetManager,
            appWidgetId: Int
        ) {
            val base = 5000 + appWidgetId * 10
            val views = RemoteViews(context.packageName, R.layout.widget_quick_tools).apply {
                setOnClickPendingIntent(
                    R.id.widget_tool_today,
                    LeafiaWidgetCoordinator.buildRoutePendingIntent(context, base + 1, "/today")
                )
                setOnClickPendingIntent(
                    R.id.widget_tool_light_meter,
                    LeafiaWidgetCoordinator.buildRoutePendingIntent(
                        context,
                        base + 2,
                        "/tools/light-meter"
                    )
                )
                setOnClickPendingIntent(
                    R.id.widget_tool_scanner,
                    LeafiaWidgetCoordinator.buildRoutePendingIntent(
                        context,
                        base + 3,
                        "/tools/scanner"
                    )
                )
                setOnClickPendingIntent(
                    R.id.widget_tool_plants,
                    LeafiaWidgetCoordinator.buildRoutePendingIntent(context, base + 4, "/plants")
                )
            }
            manager.updateAppWidget(appWidgetId, views)
        }
    }
}

class LeafiaDaylightWidgetProvider : AppWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray
    ) {
        for (id in appWidgetIds) {
            updateWidget(context, appWidgetManager, id)
        }
    }

    companion object {
        fun refreshAll(context: Context) {
            val manager = AppWidgetManager.getInstance(context)
            val ids = manager.getAppWidgetIds(
                ComponentName(context, LeafiaDaylightWidgetProvider::class.java)
            )
            for (id in ids) {
                updateWidget(context, manager, id)
            }
        }

        private fun updateWidget(
            context: Context,
            manager: AppWidgetManager,
            appWidgetId: Int
        ) {
            val prefs = context.getSharedPreferences(
                LeafiaDueTodayWidgetProvider.PREFS_NAME,
                Context.MODE_PRIVATE
            )
            val views = RemoteViews(context.packageName, R.layout.widget_daylight_strip).apply {
                setTextViewText(
                    R.id.widget_daylight_window,
                    prefs.getString(
                        LeafiaWidgetCoordinator.KEY_DAYLIGHT_WINDOW,
                        "06:00 – 18:00 Daylight"
                    )
                )
                setTextViewText(
                    R.id.widget_daylight_weather,
                    prefs.getString(
                        LeafiaWidgetCoordinator.KEY_DAYLIGHT_WEATHER,
                        "22°C · 64% humidity"
                    )
                )
                setTextViewText(
                    R.id.widget_daylight_rhythm,
                    prefs.getString(
                        LeafiaWidgetCoordinator.KEY_DAYLIGHT_RHYTHM,
                        "Spring–Fall"
                    )
                )
                setOnClickPendingIntent(
                    R.id.widget_daylight_root,
                    LeafiaWidgetCoordinator.buildRoutePendingIntent(
                        context,
                        6000 + appWidgetId,
                        "/today"
                    )
                )
            }
            manager.updateAppWidget(appWidgetId, views)
        }
    }
}
