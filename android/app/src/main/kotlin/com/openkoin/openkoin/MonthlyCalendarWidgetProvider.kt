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
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetPlugin

/**
 * Privacy-safe Android home-screen widget rendering the current month's
 * spending status as a 7-column color-coded calendar grid + percentage summary.
 */
class MonthlyCalendarWidgetProvider : AppWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
    ) {
        val prefs = HomeWidgetPlugin.getData(context)
        val monthTitle = prefs.getString("month_title", "This Month") ?: "This Month"
        val monthUsedPct = prefs.getInt("month_used_pct", 0)
        val summary =
            prefs.getString("month_summary", "Open OpenKoin to sync") ?: "Open OpenKoin to sync"
        val daysCsv = prefs.getString("month_days_csv", "") ?: ""

        val calendarBitmap = renderCalendarBitmap(daysCsv)

        val launchIntent = Intent(context, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
        }
        val pendingIntent = PendingIntent.getActivity(
            context,
            102,
            launchIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )

        for (widgetId in appWidgetIds) {
            val views = RemoteViews(context.packageName, R.layout.widget_monthly_calendar).apply {
                setTextViewText(R.id.month_title, monthTitle)
                setTextViewText(R.id.month_pct_badge, "$monthUsedPct% used")
                setTextViewText(R.id.month_summary, summary)
                setImageViewBitmap(R.id.month_calendar_image, calendarBitmap)
                setOnClickPendingIntent(R.id.monthly_widget_root, pendingIntent)
            }
            appWidgetManager.updateAppWidget(widgetId, views)
        }
    }

    private fun renderCalendarBitmap(daysCsv: String): Bitmap {
        val width = 700
        val height = 430
        val bitmap = Bitmap.createBitmap(width, height, Bitmap.Config.ARGB_8888)
        val canvas = Canvas(bitmap)

        val cols = 7
        val headerHeight = 46f
        val rows = 6
        val gap = 8f
        val cellW = (width - gap * (cols - 1)) / cols.toFloat()
        val cellH = (height - headerHeight - gap * (rows - 1)) / rows.toFloat()

        val headerPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            color = Color.parseColor("#6B7280")
            textSize = 24f
            typeface = Typeface.create(Typeface.DEFAULT, Typeface.BOLD)
            textAlign = Paint.Align.CENTER
        }
        val weekdays = arrayOf("M", "T", "W", "T", "F", "S", "S")
        for (c in 0 until cols) {
            val cx = c * (cellW + gap) + cellW / 2f
            canvas.drawText(weekdays[c], cx, 29f, headerPaint)
        }

        val cells = if (daysCsv.isBlank()) emptyList() else daysCsv.split(",")
        val fillPaint = Paint(Paint.ANTI_ALIAS_FLAG)
        val strokePaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            style = Paint.Style.STROKE
            strokeWidth = 4f
            color = Color.parseColor("#0F1115")
        }
        val dayPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            textSize = 24f
            typeface = Typeface.create(Typeface.DEFAULT, Typeface.BOLD)
            textAlign = Paint.Align.CENTER
        }
        val rect = RectF()
        val radius = 14f

        for (i in 0 until 42) {
            val raw = cells.getOrNull(i) ?: continue
            val isToday = raw.endsWith("*")
            val cleaned = if (isToday) raw.dropLast(1) else raw
            val parts = cleaned.split(":")
            if (parts.size < 2) continue
            val dayNum = parts[0].toIntOrNull() ?: 0
            val status = parts[1]
            if (dayNum <= 0 || status == "e") continue

            val row = i / cols
            val col = i % cols
            val left = col * (cellW + gap)
            val top = headerHeight + row * (cellH + gap)
            rect.set(left, top, left + cellW, top + cellH)

            val (bg, fg) = when (status) {
                "g" -> Color.parseColor("#A2ECC8") to Color.parseColor("#0F1115")
                "w" -> Color.parseColor("#FDE68A") to Color.parseColor("#0F1115")
                "r" -> Color.parseColor("#FECDD3") to Color.parseColor("#9F1239")
                "n" -> Color.parseColor("#EEF2F6") to Color.parseColor("#374151")
                else -> Color.parseColor("#F6F7F9") to Color.parseColor("#9CA3AF")
            }

            fillPaint.color = bg
            canvas.drawRoundRect(rect, radius, radius, fillPaint)
            if (isToday) {
                canvas.drawRoundRect(rect, radius, radius, strokePaint)
            }

            dayPaint.color = fg
            val textY = rect.centerY() - (dayPaint.descent() + dayPaint.ascent()) / 2f
            canvas.drawText(dayNum.toString(), rect.centerX(), textY, dayPaint)
        }

        return bitmap
    }
}
