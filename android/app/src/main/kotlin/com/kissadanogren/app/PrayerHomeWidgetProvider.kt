package com.kissadanogren.app

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.widget.RemoteViews

class PrayerHomeWidgetProvider : AppWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray
    ) {
        for (appWidgetId in appWidgetIds) {
            updateAppWidget(context, appWidgetManager, appWidgetId)
        }
    }

    companion object {
        private const val PREFS_NAME = "ko_home_widget_prefs"

        fun saveAndRefresh(
            context: Context,
            cityName: String,
            nextPrayerName: String,
            nextPrayerTime: String,
            hijriDate: String
        ) {
            context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
                .edit()
                .putString("cityName", cityName)
                .putString("nextPrayerName", nextPrayerName)
                .putString("nextPrayerTime", nextPrayerTime)
                .putString("hijriDate", hijriDate)
                .apply()

            val manager = AppWidgetManager.getInstance(context)
            val component = ComponentName(context, PrayerHomeWidgetProvider::class.java)
            val ids = manager.getAppWidgetIds(component)
            for (id in ids) {
                updateAppWidget(context, manager, id)
            }
        }

        private fun updateAppWidget(
            context: Context,
            appWidgetManager: AppWidgetManager,
            appWidgetId: Int
        ) {
            val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            val city = prefs.getString("cityName", "İstanbul") ?: "İstanbul"
            val nextName = prefs.getString("nextPrayerName", "Sıradaki Vakit") ?: "Sıradaki Vakit"
            val nextTime = prefs.getString("nextPrayerTime", "--:--") ?: "--:--"
            val hijri = prefs.getString("hijriDate", "Kıssadan Öğren") ?: "Kıssadan Öğren"

            val views = RemoteViews(context.packageName, R.layout.prayer_home_widget)
            views.setTextViewText(R.id.widget_city_hijri, "$city • $hijri")
            views.setTextViewText(R.id.widget_prayer_label, nextName)
            views.setTextViewText(R.id.widget_prayer_time, nextTime)

            val launchIntent = Intent(context, MainActivity::class.java)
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
