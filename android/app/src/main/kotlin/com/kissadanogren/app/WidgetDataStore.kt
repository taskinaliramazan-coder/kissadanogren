package com.kissadanogren.app

import android.app.AlarmManager
import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.graphics.Color
import android.net.Uri
import android.os.Build
import android.os.SystemClock
import android.widget.RemoteViews
import java.util.Calendar

data class WidgetVisualTheme(
    val bgColor: Int,
    val primaryText: Int,
    val secondaryText: Int,
    val accentText: Int,
    val pillDrawable: Int,
    val bgDrawable: Int,
    val bgAlphaInt: Int,
    val showHijri: Boolean,
)

object WidgetDataStore {
    const val PREFS_NAME = "ko_home_widget_prefs"
    const val ACTION_REFRESH_WIDGETS = "com.kissadanogren.app.ACTION_REFRESH_WIDGETS"

    fun prefs(context: Context): SharedPreferences =
        context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)

    fun savePrayerPayload(
        context: Context,
        cityName: String,
        nextPrayerName: String,
        nextPrayerTime: String,
        hijriDate: String,
        nextPrayerEpochMs: Long,
        currentPrayerKey: String,
        fajr: String,
        sunrise: String,
        dhuhr: String,
        asr: String,
        maghrib: String,
        isha: String,
        countdownLabel: String,
        quranLabel: String,
        tasbihLabel: String,
    ) {
        prefs(context).edit()
            .putString("cityName", cityName)
            .putString("nextPrayerName", nextPrayerName)
            .putString("nextPrayerTime", nextPrayerTime)
            .putString("hijriDate", hijriDate)
            .putLong("nextPrayerEpochMs", nextPrayerEpochMs)
            .putString("currentPrayerKey", currentPrayerKey)
            .putString("time_fajr", fajr)
            .putString("time_sunrise", sunrise)
            .putString("time_dhuhr", dhuhr)
            .putString("time_asr", asr)
            .putString("time_maghrib", maghrib)
            .putString("time_isha", isha)
            .putString("lbl_countdown", countdownLabel)
            .putString("lbl_quran", quranLabel)
            .putString("lbl_tasbih", tasbihLabel)
            .apply()
        scheduleNextRefresh(context, nextPrayerEpochMs)
    }

    fun saveEditorialPayload(
        context: Context,
        hisseTitle: String,
        hisseBody: String,
        hisseSource: String,
        ayetTitle: String,
        ayetBody: String,
        ayetSource: String,
        hadisTitle: String,
        hadisBody: String,
        hadisSource: String,
        cycleLabel: String,
    ) {
        prefs(context).edit()
            .putString("ed_title_0", hisseTitle)
            .putString("ed_body_0", hisseBody)
            .putString("ed_src_0", hisseSource)
            .putString("ed_title_1", ayetTitle)
            .putString("ed_body_1", ayetBody)
            .putString("ed_src_1", ayetSource)
            .putString("ed_title_2", hadisTitle)
            .putString("ed_body_2", hadisBody)
            .putString("ed_src_2", hadisSource)
            .putString("ed_cycle_label", cycleLabel)
            .apply()
    }

    fun saveTasbihAndGardenPayload(
        context: Context,
        tasbihTitle: String,
        tasbihCount: Int,
        tasbihTarget: Int,
        gardenSummary: String,
        tapHint: String,
    ) {
        prefs(context).edit()
            .putString("tasbihTitle", tasbihTitle)
            .putInt("tasbihCount", tasbihCount)
            .putInt("tasbihTarget", if (tasbihTarget <= 0) 33 else tasbihTarget)
            .putString("gardenSummary", gardenSummary)
            .putString("tasbihTapHint", tapHint)
            .apply()
    }

    fun saveStyle(
        context: Context,
        themeId: String,
        opacityPercent: Int,
        radiusMode: String,
        showHijri: Boolean,
    ) {
        val safeOpacity = opacityPercent.coerceIn(30, 100)
        prefs(context).edit()
            .putString("styleTheme", themeId)
            .putInt("styleOpacity", safeOpacity)
            .putString("styleRadius", radiusMode)
            .putBoolean("styleShowHijri", showHijri)
            .apply()
    }

    fun incrementTasbihFromWidget(context: Context): Pair<Int, Int> {
        val p = prefs(context)
        val target = p.getInt("tasbihTarget", 33).coerceAtLeast(1)
        val current = p.getInt("tasbihCount", 0)
        val next = if (current >= target) 1 else current + 1
        val pendingDelta = p.getInt("pendingTasbihDelta", 0) + 1
        p.edit()
            .putInt("tasbihCount", next)
            .putInt("pendingTasbihDelta", pendingDelta)
            .apply()
        return Pair(next, target)
    }

    fun consumePendingTasbihDelta(context: Context): Int {
        val p = prefs(context)
        val delta = p.getInt("pendingTasbihDelta", 0)
        if (delta > 0) {
            p.edit().putInt("pendingTasbihDelta", 0).apply()
        }
        return delta
    }

    fun cycleEditorialIndex(context: Context): Int {
        val p = prefs(context)
        val next = (p.getInt("editorialIndex", 0) + 1) % 3
        p.edit().putInt("editorialIndex", next).apply()
        return next
    }

    fun readTheme(context: Context): WidgetVisualTheme {
        val p = prefs(context)
        val themeId = p.getString("styleTheme", "sage") ?: "sage"
        val opacityPercent = p.getInt("styleOpacity", 96).coerceIn(30, 100)
        val radiusMode = p.getString("styleRadius", "balanced") ?: "balanced"
        val showHijri = p.getBoolean("styleShowHijri", true)

        val bgDrawable = when (radiusMode) {
            "soft" -> R.drawable.widget_card_soft
            "sharp" -> R.drawable.widget_card_sharp
            else -> R.drawable.widget_card_balanced
        }
        val alphaInt = ((opacityPercent / 100.0) * 255.0).toInt().coerceIn(76, 255)

        return when (themeId) {
            "paper" -> WidgetVisualTheme(
                bgColor = Color.parseColor("#F5F0E6"),
                primaryText = Color.parseColor("#182B2D"),
                secondaryText = Color.parseColor("#476264"),
                accentText = Color.parseColor("#1D5B54"),
                pillDrawable = R.drawable.widget_pill_dark,
                bgDrawable = bgDrawable,
                bgAlphaInt = alphaInt,
                showHijri = showHijri,
            )

            "night" -> WidgetVisualTheme(
                bgColor = Color.parseColor("#101A1C"),
                primaryText = Color.parseColor("#ECF4F2"),
                secondaryText = Color.parseColor("#9DBBB6"),
                accentText = Color.parseColor("#7EC7BC"),
                pillDrawable = R.drawable.widget_pill_light,
                bgDrawable = bgDrawable,
                bgAlphaInt = alphaInt,
                showHijri = showHijri,
            )

            "glass" -> WidgetVisualTheme(
                bgColor = Color.parseColor("#1C3236"),
                primaryText = Color.parseColor("#FFFFFF"),
                secondaryText = Color.parseColor("#D5EAE6"),
                accentText = Color.parseColor("#92DDD0"),
                pillDrawable = R.drawable.widget_pill_light,
                bgDrawable = bgDrawable,
                bgAlphaInt = alphaInt.coerceAtMost(200),
                showHijri = showHijri,
            )

            else -> WidgetVisualTheme(
                bgColor = Color.parseColor("#163C40"),
                primaryText = Color.parseColor("#F6FBF9"),
                secondaryText = Color.parseColor("#B4D6D0"),
                accentText = Color.parseColor("#8CD8CB"),
                pillDrawable = R.drawable.widget_pill_light,
                bgDrawable = bgDrawable,
                bgAlphaInt = alphaInt,
                showHijri = showHijri,
            )
        }
    }

    fun applyCardBackground(views: RemoteViews, theme: WidgetVisualTheme) {
        views.setImageViewResource(R.id.widget_bg_image, theme.bgDrawable)
        views.setInt(R.id.widget_bg_image, "setColorFilter", theme.bgColor)
        views.setInt(R.id.widget_bg_image, "setImageAlpha", theme.bgAlphaInt)
    }

    fun bindCountdownChronometer(
        views: RemoteViews,
        chronometerId: Int,
        nextPrayerEpochMs: Long,
        fallbackTime: String,
    ) {
        val nowMs = System.currentTimeMillis()
        val remainingMs = nextPrayerEpochMs - nowMs
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N && remainingMs > 1000L && remainingMs < 86_400_000L) {
            val base = SystemClock.elapsedRealtime() + remainingMs
            views.setChronometerCountDown(chronometerId, true)
            views.setChronometer(chronometerId, base, "%s", true)
        } else {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
                views.setChronometerCountDown(chronometerId, false)
            }
            views.setChronometer(chronometerId, SystemClock.elapsedRealtime(), fallbackTime, false)
        }
    }

    fun buildDeepLinkPendingIntent(
        context: Context,
        uriString: String,
        requestCode: Int,
    ): PendingIntent {
        val intent = Intent(Intent.ACTION_VIEW, Uri.parse(uriString), context, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or
                Intent.FLAG_ACTIVITY_CLEAR_TOP or
                Intent.FLAG_ACTIVITY_SINGLE_TOP
        }
        return PendingIntent.getActivity(
            context,
            requestCode,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
    }

    fun refreshAllWidgets(context: Context) {
        PrayerHomeWidgetProvider.refreshAll(context)
        PrayerStripWidgetProvider.refreshAll(context)
        EditorialDailyWidgetProvider.refreshAll(context)
        QuickTasbihWidgetProvider.refreshAll(context)
    }

    fun requestPinWidget(context: Context, widgetKind: String): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return false
        val manager = AppWidgetManager.getInstance(context)
        if (!manager.isRequestPinAppWidgetSupported) return false
        val providerClass = when (widgetKind) {
            "strip" -> PrayerStripWidgetProvider::class.java
            "editorial" -> EditorialDailyWidgetProvider::class.java
            "tasbih" -> QuickTasbihWidgetProvider::class.java
            else -> PrayerHomeWidgetProvider::class.java
        }
        val component = ComponentName(context, providerClass)
        return try {
            manager.requestPinAppWidget(component, null, null)
        } catch (_: Exception) {
            false
        }
    }

    fun scheduleNextRefresh(context: Context, nextPrayerEpochMs: Long) {
        try {
            val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as? AlarmManager ?: return
            val nowMs = System.currentTimeMillis()
            val midnightCal = Calendar.getInstance().apply {
                add(Calendar.DAY_OF_YEAR, 1)
                set(Calendar.HOUR_OF_DAY, 0)
                set(Calendar.MINUTE, 1)
                set(Calendar.SECOND, 0)
                set(Calendar.MILLISECOND, 0)
            }
            val candidate = if (nextPrayerEpochMs > nowMs + 15_000L) {
                minOf(nextPrayerEpochMs + 2_000L, midnightCal.timeInMillis)
            } else {
                midnightCal.timeInMillis
            }

            val intent = Intent(context, WidgetRefreshReceiver::class.java).apply {
                action = ACTION_REFRESH_WIDGETS
            }
            val pending = PendingIntent.getBroadcast(
                context,
                9401,
                intent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
            )
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                alarmManager.setAndAllowWhileIdle(AlarmManager.RTC, candidate, pending)
            } else {
                alarmManager.set(AlarmManager.RTC, candidate, pending)
            }
        } catch (_: Exception) {
            // AlarmManager izin/kısıtlı cihazlarda sessizce standart periyoda düşer.
        }
    }
}
