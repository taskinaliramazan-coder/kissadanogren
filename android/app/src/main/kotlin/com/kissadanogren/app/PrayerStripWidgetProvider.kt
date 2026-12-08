package com.kissadanogren.app

import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.widget.RemoteViews

class PrayerStripWidgetProvider : AppWidgetProvider() {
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
        fun refreshAll(context: Context) {
            val manager = AppWidgetManager.getInstance(context)
            val component = ComponentName(context, PrayerStripWidgetProvider::class.java)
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

            val city = prefs.getString("cityName", "İstanbul") ?: "İstanbul"
            val nextName = prefs.getString("nextPrayerName", "Sıradaki Vakit") ?: "Sıradaki Vakit"
            val nextTime = prefs.getString("nextPrayerTime", "--:--") ?: "--:--"
            val nextEpochMs = prefs.getLong("nextPrayerEpochMs", 0L)
            val quranLbl = prefs.getString("lbl_quran", "Kur’an") ?: "Kur’an"
            val tasbihLbl = prefs.getString("lbl_tasbih", "Tesbih") ?: "Tesbih"

            val views = RemoteViews(context.packageName, R.layout.prayer_strip_widget)
            WidgetDataStore.applyCardBackground(views, theme)

            views.setTextViewText(R.id.strip_city_prayer, "$city • $nextName $nextTime")
            views.setTextColor(R.id.strip_city_prayer, theme.accentText)

            views.setTextColor(R.id.strip_countdown, theme.primaryText)
            WidgetDataStore.bindCountdownChronometer(
                views = views,
                chronometerId = R.id.strip_countdown,
                nextPrayerEpochMs = nextEpochMs,
                fallbackTime = nextTime,
            )

            views.setTextViewText(R.id.strip_btn_quran, quranLbl)
            views.setTextColor(R.id.strip_btn_quran, theme.primaryText)
            views.setInt(R.id.strip_btn_quran, "setBackgroundResource", theme.pillDrawable)

            views.setTextViewText(R.id.strip_btn_tasbih, tasbihLbl)
            views.setTextColor(R.id.strip_btn_tasbih, theme.primaryText)

            views.setOnClickPendingIntent(
                R.id.strip_vakit_area,
                WidgetDataStore.buildDeepLinkPendingIntent(context, "kissadanogren://vakit", 2001),
            )
            views.setOnClickPendingIntent(
                R.id.strip_btn_quran,
                WidgetDataStore.buildDeepLinkPendingIntent(context, "kissadanogren://quran", 2002),
            )
            views.setOnClickPendingIntent(
                R.id.strip_btn_tasbih,
                WidgetDataStore.buildDeepLinkPendingIntent(context, "kissadanogren://tasbih", 2003),
            )

            appWidgetManager.updateAppWidget(appWidgetId, views)
        }
    }
}
