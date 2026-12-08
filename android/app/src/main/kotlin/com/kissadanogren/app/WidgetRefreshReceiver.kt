package com.kissadanogren.app

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent

class WidgetRefreshReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val action = intent.action ?: return
        when (action) {
            Intent.ACTION_BOOT_COMPLETED,
            Intent.ACTION_MY_PACKAGE_REPLACED,
            Intent.ACTION_TIMEZONE_CHANGED,
            Intent.ACTION_DATE_CHANGED,
            WidgetDataStore.ACTION_REFRESH_WIDGETS -> {
                WidgetDataStore.refreshAllWidgets(context)
                val nextEpoch = WidgetDataStore.prefs(context).getLong("nextPrayerEpochMs", 0L)
                WidgetDataStore.scheduleNextRefresh(context, nextEpoch)
            }
        }
    }
}
