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
 * Privacy-safe LeetCode-inspired Android home-screen widget displaying:
 * - Obsidian Dark / clean Light matte card
 * - Progress headline (`onTrack / tracked days`) + streak badge
 * - Concentric 3-ring radial gauge (On track, Near limit, Monthly pace)
 * - 4-month aligned dot heatmap matrix (`SEP`, `OCT`, `NOV`, `DEC`)
 * (percentage/count-only, zero raw currency amounts).
 */
class MonthlyCalendarWidgetProvider : AppWidgetProvider() {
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

        val monthOnTrack = prefs.getInt("month_on_track_days", 0)
        val monthWarn = prefs.getInt("month_warn_days", 0)
        val monthOver = prefs.getInt("month_over_days", 0)
        val monthDaysInMonth = prefs.getInt("month_days_in_month", 31).coerceAtLeast(1)
        val monthTracked = prefs.getInt("month_days_tracked", 0)
        val monthUsedPct = prefs.getInt("month_used_pct", 0)
        val streakDays = prefs.getInt("streak_days", 0)
        val labelsCsv = prefs.getString("heatmap_labels", "SEP,OCT,NOV,DEC") ?: "SEP,OCT,NOV,DEC"
        val startsCsv = prefs.getString("heatmap_start_weekdays", "1,3,6,1") ?: "1,3,6,1"
        val heatmapCsv = prefs.getString("heatmap_csv", "") ?: ""

        val options = appWidgetManager.getAppWidgetOptions(widgetId)
        val widthDp = options.getInt(AppWidgetManager.OPTION_APPWIDGET_MAX_WIDTH, 340)
            .coerceIn(240, 480)
        val heightDp = options.getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_HEIGHT, 210)
            .coerceIn(170, 320)

        val bitmap = renderHeatmapBitmap(
            width = 920,
            height = (920f * (heightDp.toFloat() / widthDp.toFloat())).toInt().coerceIn(500, 680),
            p = p,
            monthOnTrack = monthOnTrack,
            monthWarn = monthWarn,
            monthOver = monthOver,
            monthDaysInMonth = monthDaysInMonth,
            monthTracked = monthTracked,
            monthUsedPct = monthUsedPct,
            streakDays = streakDays,
            labelsCsv = labelsCsv,
            startsCsv = startsCsv,
            heatmapCsv = heatmapCsv,
        )

        val launchIntent = Intent(context, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
        }
        val pendingIntent = PendingIntent.getActivity(
            context,
            102,
            launchIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )

        val views = RemoteViews(context.packageName, R.layout.widget_monthly_calendar).apply {
            setImageViewBitmap(R.id.month_calendar_image, bitmap)
            setOnClickPendingIntent(R.id.monthly_widget_root, pendingIntent)
        }
        appWidgetManager.updateAppWidget(widgetId, views)
    }

    private fun renderHeatmapBitmap(
        width: Int,
        height: Int,
        p: WidgetCanvasHelper.Palette,
        monthOnTrack: Int,
        monthWarn: Int,
        monthOver: Int,
        monthDaysInMonth: Int,
        monthTracked: Int,
        monthUsedPct: Int,
        streakDays: Int,
        labelsCsv: String,
        startsCsv: String,
        heatmapCsv: String,
    ): Bitmap {
        val bitmap = Bitmap.createBitmap(width, height, Bitmap.Config.ARGB_8888)
        val canvas = Canvas(bitmap)
        val w = width.toFloat()
        val h = height.toFloat()
        val pad = 46f

        WidgetCanvasHelper.drawCardBackground(canvas, w, h, 58f, p)

        // Header label
        val titlePaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            color = if (monthOver > 0) p.warn else p.good
            textSize = 30f
            typeface = Typeface.create(Typeface.DEFAULT, Typeface.BOLD)
        }
        canvas.drawText("Progress", pad, pad + 26f, titlePaint)

        // Streak pill beside "Progress" when active
        if (streakDays > 0) {
            val streakText = "${streakDays}d streak"
            val sp = Paint(Paint.ANTI_ALIAS_FLAG).apply {
                color = p.textPrimary
                textSize = 21f
                typeface = Typeface.create(Typeface.DEFAULT, Typeface.BOLD)
                textAlign = Paint.Align.CENTER
            }
            val titleW = titlePaint.measureText("Progress")
            val badgeW = sp.measureText(streakText) + 34f
            val rect = RectF(pad + titleW + 18f, pad - 4f, pad + titleW + 18f + badgeW, pad + 34f)
            val bg = Paint(Paint.ANTI_ALIAS_FLAG).apply { color = p.pillBg }
            canvas.drawRoundRect(rect, 999f, 999f, bg)
            val ty = rect.centerY() - (sp.descent() + sp.ascent()) / 2f
            canvas.drawText(streakText, rect.centerX(), ty, sp)
        }

        // Big hero metric: "18 /31" (on-track days out of days in month)
        val heroStr = "$monthOnTrack"
        val denomStr = " /$monthDaysInMonth days"
        val heroPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            color = p.textPrimary
            textSize = 90f
            typeface = Typeface.create(Typeface.DEFAULT, Typeface.BOLD)
            letterSpacing = -0.02f
        }
        val heroY = pad + 114f
        canvas.drawText(heroStr, pad, heroY, heroPaint)

        val heroW = heroPaint.measureText(heroStr)
        val denomPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            color = p.textSubtle
            textSize = 31f
            typeface = Typeface.create(Typeface.DEFAULT, Typeface.NORMAL)
        }
        canvas.drawText(denomStr, pad + heroW + 4f, heroY, denomPaint)

        // Concentric 3-ring radial gauge top-right (LeetCode style)
        val ringOuterR = 66f
        val ringCx = w - pad - ringOuterR - 8f
        val ringCy = pad + 68f
        val goodRatio = if (monthTracked <= 0) 0f else ((monthOnTrack - monthWarn).coerceAtLeast(0).toFloat() / monthTracked)
        val warnRatio = if (monthTracked <= 0) 0f else (monthWarn.toFloat() / monthTracked)
        val paceRatio = (monthUsedPct / 100f).coerceIn(0f, 1f)
        val paceColor = if (monthUsedPct > 100) p.over else if (monthUsedPct >= 80) p.warn else p.accentBlue

        WidgetCanvasHelper.drawConcentricRings(
            canvas = canvas,
            cx = ringCx,
            cy = ringCy,
            outerRadius = ringOuterR,
            strokeWidth = 11.5f,
            gap = 7.5f,
            outerRatio = goodRatio,
            midRatio = warnRatio,
            innerRatio = paceRatio,
            outerColor = p.good,
            midColor = p.warn,
            innerColor = paceColor,
            isDark = p.isDark,
        )

        // 4-Month Dot Heatmap Matrix (SEP  OCT  NOV  DEC)
        val labels = labelsCsv.split(",")
        val starts = startsCsv.split(",")
        val monthBlocks = if (heatmapCsv.isBlank()) emptyList() else heatmapCsv.split("|")

        val gridTop = heroY + 46f
        val footerHeight = 76f
        val monthLabelH = 38f
        val availableH = h - gridTop - footerHeight - monthLabelH
        val availableW = w - pad * 2f

        val dotGap = 9f
        val rows = 7
        val dotSizeByH = (availableH - dotGap * (rows - 1)) / rows.toFloat()

        // Pre-compute number of columns per month (5 or 6 week columns)
        val monthCols = IntArray(4) { m ->
            val days = monthBlocks.getOrNull(m)?.split(",")?.size ?: 30
            val startWd = starts.getOrNull(m)?.toIntOrNull()?.coerceIn(0, 6) ?: 0
            ((startWd + days + 6) / 7).coerceIn(4, 6)
        }
        val totalCols = monthCols.sum()
        val monthGap = 30f
        val dotSizeByW = (availableW - monthGap * 3f - dotGap * (totalCols - 4)) / totalCols.toFloat()
        val dotSize = minOf(dotSizeByH, dotSizeByW).coerceIn(14f, 34f)
        val dotRadius = dotSize * 0.34f // soft squircle-circle matching Photo 1

        // Center the 4-month block horizontally
        val actualBlockW =
            monthCols.sumOf { (it * dotSize + (it - 1) * dotGap).toDouble() }.toFloat() + monthGap * 3f
        var cursorX = (w - actualBlockW) / 2f
        val actualGridH = rows * dotSize + (rows - 1) * dotGap
        val actualGridTop = gridTop + (availableH - actualGridH) / 2f

        val dotPaint = Paint(Paint.ANTI_ALIAS_FLAG)
        val todayRingPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            style = Paint.Style.STROKE
            strokeWidth = 3.2f
            color = p.todayRing
        }
        val monthLabelPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            color = p.textSubtle
            textSize = 22f
            typeface = Typeface.create(Typeface.DEFAULT, Typeface.BOLD)
            textAlign = Paint.Align.CENTER
            letterSpacing = 0.06f
        }
        val rect = RectF()

        for (m in 0 until 4) {
            val cols = monthCols[m]
            val startWd = starts.getOrNull(m)?.toIntOrNull()?.coerceIn(0, 6) ?: 0
            val rawDays = monthBlocks.getOrNull(m)?.split(",") ?: List(30) { "p" }
            val monthWidth = cols * dotSize + (cols - 1) * dotGap

            for (dIdx in rawDays.indices) {
                val raw = rawDays[dIdx]
                val isToday = raw.endsWith("*")
                val status = if (isToday) raw.dropLast(1) else raw

                val cellIndex = startWd + dIdx
                val col = cellIndex / 7
                val row = cellIndex % 7

                val left = cursorX + col * (dotSize + dotGap)
                val top = actualGridTop + row * (dotSize + dotGap)
                rect.set(left, top, left + dotSize, top + dotSize)

                dotPaint.color = WidgetCanvasHelper.statusDotColor(status, p)
                canvas.drawRoundRect(rect, dotRadius, dotRadius, dotPaint)

                if (isToday) {
                    val halo = RectF(left - 4f, top - 4f, left + dotSize + 4f, top + dotSize + 4f)
                    canvas.drawRoundRect(halo, dotRadius + 3f, dotRadius + 3f, todayRingPaint)
                }
            }

            // Month short label below its dot block
            val lbl = labels.getOrNull(m) ?: ""
            canvas.drawText(
                lbl,
                cursorX + monthWidth / 2f,
                actualGridTop + actualGridH + 34f,
                monthLabelPaint,
            )

            cursorX += monthWidth + monthGap
        }

        // Bottom slim legend + summary bar
        val footerY = h - pad + 4f
        val legendItems = listOf(
            p.good to "Good",
            p.warn to "Near",
            p.over to "Over",
        )
        val legendTextPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            color = p.textSubtle
            textSize = 21f
            typeface = Typeface.create(Typeface.DEFAULT, Typeface.BOLD)
        }
        var lx = pad
        for ((color, text) in legendItems) {
            dotPaint.color = color
            canvas.drawCircle(lx + 7f, footerY - 7f, 7f, dotPaint)
            canvas.drawText(text, lx + 21f, footerY, legendTextPaint)
            lx += 21f + legendTextPaint.measureText(text) + 22f
        }

        val summaryPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            color = p.textMuted
            textSize = 22f
            typeface = Typeface.create(Typeface.DEFAULT, Typeface.BOLD)
            textAlign = Paint.Align.RIGHT
        }
        val summaryStr = "$monthUsedPct% used  •  $monthOver over"
        canvas.drawText(summaryStr, w - pad, footerY, summaryPaint)

        return bitmap
    }
}
