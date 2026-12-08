package com.kissadanogren.app

import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.widget.RemoteViews

class PrayerHomeWidgetProvider : AppWidgetProvider() {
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
        fun saveAndRefresh(
            context: Context,
            cityName: String,
            nextPrayerName: String,
            nextPrayerTime: String,
            hijriDate: String,
        ) {
            val p = WidgetDataStore.prefs(context)
            p.edit()
                .putString("cityName", cityName)
                .putString("nextPrayerName", nextPrayerName)
                .putString("nextPrayerTime", nextPrayerTime)
                .putString("hijriDate", hijriDate)
                .apply()
            refreshAll(context)
        }

        fun refreshAll(context: Context) {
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
            appWidgetId: Int,
        ) {
            val prefs = WidgetDataStore.prefs(context)
            val theme = WidgetDataStore.readTheme(context)

            val city = prefs.getString("cityName", "İstanbul") ?: "İstanbul"
            val nextName = prefs.getString("nextPrayerName", "Sıradaki Vakit") ?: "Sıradaki Vakit"
            val nextTime = prefs.getString("nextPrayerTime", "--:--") ?: "--:--"
            val hijri = prefs.getString("hijriDate", "Kıssadan Öğren") ?: "Kıssadan Öğren"
            val nextEpochMs = prefs.getLong("nextPrayerEpochMs", 0L)
            val activeKey = prefs.getString("currentPrayerKey", "") ?: ""
            val countdownLabel = prefs.getString("lbl_countdown", "Kalan") ?: "Kalan"

            val views = RemoteViews(context.packageName, R.layout.prayer_home_widget)
            WidgetDataStore.applyCardBackground(views, theme)

            val headerText = if (theme.showHijri && hijri.isNotBlank()) "$city • $hijri" else city
            views.setTextViewText(R.id.widget_city_hijri, headerText)
            views.setTextColor(R.id.widget_city_hijri, theme.accentText)

            views.setTextViewText(R.id.widget_countdown_label, countdownLabel)
            views.setTextColor(R.id.widget_countdown_label, theme.secondaryText)

            views.setTextViewText(R.id.widget_prayer_label, nextName)
            views.setTextColor(R.id.widget_prayer_label, theme.primaryText)

            views.setTextViewText(R.id.widget_prayer_time, nextTime)
            views.setTextColor(R.id.widget_prayer_time, theme.secondaryText)

            views.setTextColor(R.id.widget_countdown, theme.primaryText)
            WidgetDataStore.bindCountdownChronometer(
                views = views,
                chronometerId = R.id.widget_countdown,
                nextPrayerEpochMs = nextEpochMs,
                fallbackTime = nextTime,
            )

            val slots = listOf(
                Triple("fajr", Triple(R.id.slot_fajr, R.id.lbl_fajr, R.id.val_fajr), prefs.getString("time_fajr", "--:--") ?: "--:--"),
                Triple("sunrise", Triple(R.id.slot_sunrise, R.id.lbl_sunrise, R.id.val_sunrise), prefs.getString("time_sunrise", "--:--") ?: "--:--"),
                Triple("dhuhr", Triple(R.id.slot_dhuhr, R.id.lbl_dhuhr, R.id.val_dhuhr), prefs.getString("time_dhuhr", "--:--") ?: "--:--"),
                Triple("asr", Triple(R.id.slot_asr, R.id.lbl_asr, R.id.val_asr), prefs.getString("time_asr", "--:--") ?: "--:--"),
                Triple("maghrib", Triple(R.id.slot_maghrib, R.id.lbl_maghrib, R.id.val_maghrib), prefs.getString("time_maghrib", "--:--") ?: "--:--"),
                Triple("isha", Triple(R.id.slot_isha, R.id.lbl_isha, R.id.val_isha), prefs.getString("time_isha", "--:--") ?: "--:--"),
            )

            for ((key, ids, timeVal) in slots) {
                val (slotId, lblId, valId) = ids
                val isActive = key == activeKey
                views.setTextViewText(valId, timeVal)
                views.setTextColor(lblId, if (isActive) theme.accentText else theme.secondaryText)
                views.setTextColor(valId, if (isActive) theme.primaryText else theme.secondaryText)
                views.setInt(
                    slotId,
                    "setBackgroundResource",
                    if (isActive) R.drawable.widget_pill_accent else 0,
                )
            }

            views.setOnClickPendingIntent(
                R.id.widget_root,
                WidgetDataStore.buildDeepLinkPendingIntent(context, "kissadanogren://vakit", 1001),
            )
            appWidgetManager.updateAppWidget(appWidgetId, views)
        }
    }
}
