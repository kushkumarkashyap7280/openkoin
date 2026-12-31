package com.openkoin.openkoin

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.Context
import android.content.Intent
import android.content.res.ColorStateList
import android.graphics.Color
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetPlugin

/**
 * Privacy-safe Android home-screen widget displaying today's budget status
 * in percentages only (never exposing raw currency amounts).
 */
class DailyLimitWidgetProvider : AppWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
    ) {
        val prefs = HomeWidgetPlugin.getData(context)
        val headline = prefs.getString("daily_headline", "100% left") ?: "100% left"
        val subline =
            prefs.getString("daily_subline", "Open OpenKoin to sync") ?: "Open OpenKoin to sync"
        val status = prefs.getString("daily_status", "ok") ?: "ok"
        val progress = prefs.getInt("daily_progress", 0).coerceIn(0, 100)

        val (badgeLabel, progressColor) = when (status) {
            "over" -> "OVER" to Color.parseColor("#E11D48")
            "warn" -> "NEAR LIMIT" to Color.parseColor("#F59E0B")
            "idle" -> "NO LIMIT" to Color.parseColor("#94A3B8")
            else -> "ON TRACK" to Color.parseColor("#10B981")
        }

        val launchIntent = Intent(context, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
        }
        val pendingIntent = PendingIntent.getActivity(
            context,
            101,
            launchIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )

        for (widgetId in appWidgetIds) {
            val views = RemoteViews(context.packageName, R.layout.widget_daily_limit).apply {
                setTextViewText(R.id.daily_headline, headline)
                setTextViewText(R.id.daily_subline, subline)
                setTextViewText(R.id.daily_status_badge, badgeLabel)
                setProgressBar(R.id.daily_progress, 100, progress, false)
                setColorStateList(
                    R.id.daily_progress,
                    "setProgressTintList",
                    ColorStateList.valueOf(progressColor),
                )
                setOnClickPendingIntent(R.id.daily_widget_root, pendingIntent)
            }
            appWidgetManager.updateAppWidget(widgetId, views)
        }
    }
}
