package com.openkoin.openkoin

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.Context
import android.content.Intent
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Paint
import android.graphics.RectF
import android.graphics.Typeface
import android.os.Bundle
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetPlugin

/**
 * Privacy-safe Android home-screen widget displaying today's budget status,
 * concentric radial progress rings, streak, and 7-day habit strip
 * (percentage/count-only, zero raw currency amounts).
 */
class DailyLimitWidgetProvider : AppWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
    ) {
        for (widgetId in appWidgetIds) {
            renderWidget(context, appWidgetManager, widgetId)
        }
    }

    override fun onAppWidgetOptionsChanged(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetId: Int,
        newOptions: Bundle,
    ) {
        renderWidget(context, appWidgetManager, appWidgetId)
    }

    private fun renderWidget(
        context: Context,
        appWidgetManager: AppWidgetManager,
        widgetId: Int,
    ) {
        val prefs = HomeWidgetPlugin.getData(context)
        val themeMode = prefs.getString("widget_theme_mode", "dark") ?: "dark"
        val p = WidgetCanvasHelper.resolvePalette(context, themeMode)

        val dailyUsedPct = prefs.getInt("daily_used_pct", 0)
        val dailyLeftPct = prefs.getInt("daily_left_pct", 100)
        val status = prefs.getString("daily_status", "ok") ?: "ok"
        val headline = prefs.getString("daily_headline", "100% left") ?: "100% left"
        val monthUsedPct = prefs.getInt("month_used_pct", 0)
        val monthOnTrack = prefs.getInt("month_on_track_days", 0)
        val monthTracked = prefs.getInt("month_days_tracked", 0)
        val monthDaysLeft = prefs.getInt("month_days_left", 1)
        val streakDays = prefs.getInt("streak_days", 0)
        val weekCsv = prefs.getString("week_status_csv", "M:f,T:f,W:f,T:f,F:f,S:f,S:f")
            ?: "M:f,T:f,W:f,T:f,F:f,S:f,S:f"

        val options = appWidgetManager.getAppWidgetOptions(widgetId)
        val widthDp = options.getInt(AppWidgetManager.OPTION_APPWIDGET_MAX_WIDTH, 320)
            .coerceIn(220, 460)
        val heightDp = options.getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_HEIGHT, 152)
            .coerceIn(116, 220)

        val bitmap = renderCardBitmap(
            width = 920,
            height = (920f * (heightDp.toFloat() / widthDp.toFloat())).toInt().coerceIn(360, 520),
            p = p,
            status = status,
            headline = headline,
            dailyUsedPct = dailyUsedPct,
            dailyLeftPct = dailyLeftPct,
            monthUsedPct = monthUsedPct,
            monthOnTrack = monthOnTrack,
            monthTracked = monthTracked,
            monthDaysLeft = monthDaysLeft,
            streakDays = streakDays,
            weekCsv = weekCsv,
        )

        val launchIntent = Intent(context, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
        }
        val pendingIntent = PendingIntent.getActivity(
            context,
            101,
            launchIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )

        val views = RemoteViews(context.packageName, R.layout.widget_daily_limit).apply {
            setImageViewBitmap(R.id.daily_widget_canvas, bitmap)
            setOnClickPendingIntent(R.id.daily_widget_root, pendingIntent)
        }
        appWidgetManager.updateAppWidget(widgetId, views)
    }

    private fun renderCardBitmap(
        width: Int,
        height: Int,
        p: WidgetCanvasHelper.Palette,
        status: String,
        headline: String,
        dailyUsedPct: Int,
        dailyLeftPct: Int,
        monthUsedPct: Int,
        monthOnTrack: Int,
        monthTracked: Int,
        monthDaysLeft: Int,
        streakDays: Int,
        weekCsv: String,
    ): Bitmap {
        val bitmap = Bitmap.createBitmap(width, height, Bitmap.Config.ARGB_8888)
        val canvas = Canvas(bitmap)
        val w = width.toFloat()
        val h = height.toFloat()
        val pad = 44f

        WidgetCanvasHelper.drawCardBackground(canvas, w, h, 56f, p)

        val (statusLabel, accentColor) = when (status) {
            "over" -> "OVER LIMIT" to p.over
            "warn" -> "NEAR LIMIT" to p.warn
            "idle" -> "TRACKING" to p.accentBlue
            else -> "ON TRACK" to p.good
        }

        // Top-left label
        val labelPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            color = accentColor
            textSize = 27f
            typeface = Typeface.create(Typeface.DEFAULT, Typeface.BOLD)
            letterSpacing = 0.04f
        }
        canvas.drawText("Today", pad, pad + 26f, labelPaint)

        // Hero value split: e.g. "60%" + " / left" (or "No limit")
        val heroMain: String
        val heroSuffix: String
        when {
            status == "idle" -> {
                heroMain = "No limit"
                heroSuffix = ""
            }
            headline.contains("% over") -> {
                heroMain = headline.substringBefore(" ")
                heroSuffix = " over"
            }
            headline.contains("% left") -> {
                heroMain = "$dailyLeftPct%"
                heroSuffix = " left"
            }
            else -> {
                heroMain = headline
                heroSuffix = ""
            }
        }

        val heroPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            color = p.textPrimary
            textSize = 86f
            typeface = Typeface.create(Typeface.DEFAULT, Typeface.BOLD)
            letterSpacing = -0.02f
        }
        val heroY = pad + 112f
        canvas.drawText(heroMain, pad, heroY, heroPaint)

        if (heroSuffix.isNotEmpty()) {
            val mainWidth = heroPaint.measureText(heroMain)
            val suffixPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
                color = p.textMuted
                textSize = 36f
                typeface = Typeface.create(Typeface.DEFAULT, Typeface.BOLD)
            }
            canvas.drawText(heroSuffix, pad + mainWidth + 4f, heroY, suffixPaint)
        }

        // Metadata subline
        val subPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            color = p.textMuted
            textSize = 26f
            typeface = Typeface.create(Typeface.DEFAULT, Typeface.NORMAL)
        }
        val subParts = mutableListOf<String>()
        if (status != "idle") subParts.add("$dailyUsedPct% used today")
        if (streakDays > 0) subParts.add("${streakDays}d streak")
        subParts.add("${monthDaysLeft}d left")
        canvas.drawText(subParts.joinToString("  •  "), pad, heroY + 46f, subPaint)

        // Top-right concentric 3-ring radial gauge (LeetCode style)
        val ringOuterR = 68f
        val ringCx = w - pad - ringOuterR - 6f
        val ringCy = pad + 88f
        val outerRatio = if (status == "idle") 0f else (dailyUsedPct / 100f).coerceIn(0f, 1f)
        val midRatio = (monthUsedPct / 100f).coerceIn(0f, 1f)
        val innerRatio = if (monthTracked <= 0) 0f else (monthOnTrack.toFloat() / monthTracked).coerceIn(0f, 1f)

        WidgetCanvasHelper.drawConcentricRings(
            canvas = canvas,
            cx = ringCx,
            cy = ringCy,
            outerRadius = ringOuterR,
            strokeWidth = 11.5f,
            gap = 7.5f,
            outerRatio = outerRatio,
            midRatio = midRatio,
            innerRatio = innerRatio,
            outerColor = accentColor,
            midColor = p.accentBlue,
            innerColor = p.accentLilac,
            isDark = p.isDark,
        )

        // Sleek rounded today progress bar (inspired by Storage/Memory bar in reference)
        val barTop = heroY + 72f
        val barH = 18f
        val barRight = (ringCx - ringOuterR - 42f).coerceAtLeast(pad + 200f)
        val barTrack = RectF(pad, barTop, barRight, barTop + barH)
        val barTrackPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply { color = p.dotEmpty }
        canvas.drawRoundRect(barTrack, 999f, 999f, barTrackPaint)
        if (outerRatio > 0f) {
            val fillW = (barTrack.width() * outerRatio).coerceAtLeast(barH)
            val barFill = RectF(pad, barTop, pad + fillW, barTop + barH)
            val barFillPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply { color = accentColor }
            canvas.drawRoundRect(barFill, 999f, 999f, barFillPaint)
        }

        // Bottom inset strip with 7-day habit pills + status badge
        val stripH = 110f
        val stripTop = h - pad - stripH + 6f
        val stripRect = RectF(pad, stripTop, w - pad, stripTop + stripH)
        val stripPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            color = p.pillBg
        }
        canvas.drawRoundRect(stripRect, 28f, 28f, stripPaint)

        val entries = weekCsv.split(",")
        val dayLabelPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            textSize = 21f
            typeface = Typeface.create(Typeface.DEFAULT, Typeface.BOLD)
            textAlign = Paint.Align.CENTER
        }
        val dotPaint = Paint(Paint.ANTI_ALIAS_FLAG)
        val ringPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            style = Paint.Style.STROKE
            strokeWidth = 3f
            color = p.todayRing
        }

        // Reserve right side for compact status pill
        val pillWidth = 176f
        val daysAreaW = stripRect.width() - pillWidth - 40f
        val slotW = daysAreaW / 7f

        for (i in 0 until 7) {
            val raw = entries.getOrNull(i) ?: " :f"
            val isToday = raw.endsWith("*")
            val cleaned = if (isToday) raw.dropLast(1) else raw
            val parts = cleaned.split(":")
            val dayLbl = parts.getOrNull(0) ?: ""
            val dayStatus = parts.getOrNull(1) ?: "f"

            val cx = stripRect.left + 20f + slotW * i + slotW / 2f
            dayLabelPaint.color = if (isToday) p.textPrimary else p.textSubtle
            canvas.drawText(dayLbl, cx, stripRect.top + 36f, dayLabelPaint)

            val dotY = stripRect.top + 68f
            val dotR = 14f
            dotPaint.color = WidgetCanvasHelper.statusDotColor(dayStatus, p)
            canvas.drawCircle(cx, dotY, dotR, dotPaint)
            if (isToday) {
                canvas.drawCircle(cx, dotY, dotR + 5f, ringPaint)
            }
        }

        // Right-side status badge pill
        val badgeRect = RectF(
            stripRect.right - pillWidth - 18f,
            stripRect.centerY() - 26f,
            stripRect.right - 18f,
            stripRect.centerY() + 26f,
        )
        val badgeBg = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            color = Color.argb(
                if (p.isDark) 44 else 32,
                Color.red(accentColor),
                Color.green(accentColor),
                Color.blue(accentColor),
            )
        }
        canvas.drawRoundRect(badgeRect, 999f, 999f, badgeBg)

        val badgeTextPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            color = accentColor
            textSize = 21f
            typeface = Typeface.create(Typeface.DEFAULT, Typeface.BOLD)
            textAlign = Paint.Align.CENTER
            letterSpacing = 0.03f
        }
        val badgeTextY =
            badgeRect.centerY() - (badgeTextPaint.descent() + badgeTextPaint.ascent()) / 2f
        canvas.drawText(statusLabel, badgeRect.centerX(), badgeTextY, badgeTextPaint)

        return bitmap
    }
}
