package com.kissadanogren.app

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.widget.RemoteViews

class QuickTasbihWidgetProvider : AppWidgetProvider() {
    override fun onReceive(context: Context, intent: Intent) {
        super.onReceive(context, intent)
        if (intent.action == ACTION_INCREMENT_TASBIH) {
            WidgetDataStore.incrementTasbihFromWidget(context)
            refreshAll(context)
        }
    }

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
    ) {
        for (appWidgetId in appWidgetIds) {
            updateAppWidget(context, appWidgetManager, appWidgetId)
        }
    }

    companion object {
        const val ACTION_INCREMENT_TASBIH = "com.kissadanogren.app.ACTION_INCREMENT_TASBIH"

        fun refreshAll(context: Context) {
            val manager = AppWidgetManager.getInstance(context)
            val component = ComponentName(context, QuickTasbihWidgetProvider::class.java)
            val ids = manager.getAppWidgetIds(component)
            for (id in ids) {
                updateAppWidget(context, manager, id)
            }
        }

        private fun updateAppWidget(
            context: Context,
            appWidgetManager: AppWidgetManager,
            appWidgetId: Int,
        ) {
            val prefs = WidgetDataStore.prefs(context)
            val theme = WidgetDataStore.readTheme(context)

            val title = prefs.getString("tasbihTitle", "Sübhanallah") ?: "Sübhanallah"
            val count = prefs.getInt("tasbihCount", 0)
            val target = prefs.getInt("tasbihTarget", 33).coerceAtLeast(1)
            val garden = prefs.getString("gardenSummary", "İyilik Bahçem • 1/7") ?: "İyilik Bahçem • 1/7"
            val tapHint = prefs.getString("tasbihTapHint", "+1 Dokun") ?: "+1 Dokun"

            val views = RemoteViews(context.packageName, R.layout.quick_tasbih_widget)
            WidgetDataStore.applyCardBackground(views, theme)

            views.setTextViewText(R.id.tasbih_widget_title, title)
            views.setTextColor(R.id.tasbih_widget_title, theme.accentText)

            views.setTextViewText(R.id.tasbih_widget_count, "$count / $target")
            views.setTextColor(R.id.tasbih_widget_count, theme.primaryText)

            views.setTextViewText(R.id.tasbih_widget_tap_hint, tapHint)
            views.setTextColor(R.id.tasbih_widget_tap_hint, theme.secondaryText)

            views.setTextViewText(R.id.tasbih_widget_garden, garden)
            views.setTextColor(R.id.tasbih_widget_garden, theme.primaryText)
            views.setInt(R.id.tasbih_widget_garden, "setBackgroundResource", theme.pillDrawable)

            val incIntent = Intent(context, QuickTasbihWidgetProvider::class.java).apply {
                action = ACTION_INCREMENT_TASBIH
            }
            val incPending = PendingIntent.getBroadcast(
                context,
                4001,
                incIntent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
            )
            views.setOnClickPendingIntent(R.id.tasbih_widget_btn_plus, incPending)

            views.setOnClickPendingIntent(
                R.id.tasbih_widget_title,
                WidgetDataStore.buildDeepLinkPendingIntent(context, "kissadanogren://tasbih", 4002),
            )
            views.setOnClickPendingIntent(
                R.id.tasbih_widget_garden,
                WidgetDataStore.buildDeepLinkPendingIntent(context, "kissadanogren://garden", 4003),
            )

            appWidgetManager.updateAppWidget(appWidgetId, views)
        }
    }
}
