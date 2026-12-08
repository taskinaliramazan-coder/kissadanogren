package com.kissadanogren.app

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.widget.RemoteViews

class EditorialDailyWidgetProvider : AppWidgetProvider() {
    override fun onReceive(context: Context, intent: Intent) {
        super.onReceive(context, intent)
        if (intent.action == ACTION_CYCLE_EDITORIAL) {
            WidgetDataStore.cycleEditorialIndex(context)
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
        const val ACTION_CYCLE_EDITORIAL = "com.kissadanogren.app.ACTION_CYCLE_EDITORIAL"

        fun refreshAll(context: Context) {
            val manager = AppWidgetManager.getInstance(context)
            val component = ComponentName(context, EditorialDailyWidgetProvider::class.java)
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
            val idx = prefs.getInt("editorialIndex", 0).coerceIn(0, 2)

            val defaultTitles = arrayOf("Günün Hissesi", "Günün Ayeti", "Günün Hadisi")
            val defaultBodies = arrayOf(
                "Sabır, rüzgâr dinene kadar değil; kalbin sükûna erene kadar yürümektir.",
                "Şüphesiz güçlükle beraber bir kolaylık vardır.",
                "Ameller niyetlere göredir.",
            )
            val defaultSources = arrayOf(
                "Kıssadan Öğren • Günün Seçkisi",
                "İnşirah Suresi, 94/5",
                "Sahîh-i Buhârî, Bed’ü’l-Vahy, 1",
            )

            val title = prefs.getString("ed_title_$idx", defaultTitles[idx]) ?: defaultTitles[idx]
            val body = prefs.getString("ed_body_$idx", defaultBodies[idx]) ?: defaultBodies[idx]
            val source = prefs.getString("ed_src_$idx", defaultSources[idx]) ?: defaultSources[idx]
            val cycleLabel = prefs.getString("ed_cycle_label", "Değiştir ↻") ?: "Değiştir ↻"

            val views = RemoteViews(context.packageName, R.layout.editorial_daily_widget)
            WidgetDataStore.applyCardBackground(views, theme)

            views.setTextViewText(R.id.editorial_badge, title)
            views.setTextColor(R.id.editorial_badge, theme.accentText)

            views.setTextViewText(R.id.editorial_btn_cycle, cycleLabel)
            views.setTextColor(R.id.editorial_btn_cycle, theme.primaryText)
            views.setInt(R.id.editorial_btn_cycle, "setBackgroundResource", theme.pillDrawable)

            views.setTextViewText(R.id.editorial_body, body)
            views.setTextColor(R.id.editorial_body, theme.primaryText)

            views.setTextViewText(R.id.editorial_source, source)
            views.setTextColor(R.id.editorial_source, theme.secondaryText)

            val cycleIntent = Intent(context, EditorialDailyWidgetProvider::class.java).apply {
                action = ACTION_CYCLE_EDITORIAL
            }
            val cyclePending = PendingIntent.getBroadcast(
                context,
                3001,
                cycleIntent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
            )
            views.setOnClickPendingIntent(R.id.editorial_btn_cycle, cyclePending)

            views.setOnClickPendingIntent(
                R.id.editorial_body,
                WidgetDataStore.buildDeepLinkPendingIntent(context, "kissadanogren://kissa/today", 3002),
            )
            views.setOnClickPendingIntent(
                R.id.editorial_source,
                WidgetDataStore.buildDeepLinkPendingIntent(context, "kissadanogren://kissa/today", 3003),
            )

            appWidgetManager.updateAppWidget(appWidgetId, views)
        }
    }
}
