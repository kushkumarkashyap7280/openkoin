package com.openkoin.openkoin

import android.content.Context
import android.content.res.Configuration
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Paint
import android.graphics.RectF

/**
 * Shared visual tokens & Canvas helpers for OpenKoin's Obsidian Pastel
 * home-screen widgets (100% offline, percentage/count-only for privacy).
 */
object WidgetCanvasHelper {
    data class Palette(
        val isDark: Boolean,
        val cardBg: Int,
        val cardBorder: Int,
        val textPrimary: Int,
        val textMuted: Int,
        val textSubtle: Int,
        val pillBg: Int,
        val dotEmpty: Int,
        val dotZeroSpend: Int,
        val good: Int,
        val warn: Int,
        val over: Int,
        val accentBlue: Int,
        val accentLilac: Int,
        val todayRing: Int,
    )

    fun resolvePalette(context: Context, mode: String): Palette {
        val isDark = when (mode) {
            "light" -> false
            "system" -> {
                val nightFlag =
                    context.resources.configuration.uiMode and Configuration.UI_MODE_NIGHT_MASK
                nightFlag == Configuration.UI_MODE_NIGHT_YES
            }
            else -> true // Default to sleek Obsidian Dark on home screen
        }

        return if (isDark) {
            Palette(
                isDark = true,
                cardBg = Color.parseColor("#181C24"),
                cardBorder = Color.parseColor("#2A3140"),
                textPrimary = Color.parseColor("#F4F6FA"),
                textMuted = Color.parseColor("#9AA4B5"),
                textSubtle = Color.parseColor("#6B7587"),
                pillBg = Color.parseColor("#222836"),
                dotEmpty = Color.parseColor("#2B313E"),
                dotZeroSpend = Color.parseColor("#1E473B"),
                good = Color.parseColor("#34D399"),
                warn = Color.parseColor("#FBBF24"),
                over = Color.parseColor("#FB7185"),
                accentBlue = Color.parseColor("#8BA8F8"),
                accentLilac = Color.parseColor("#D49AF0"),
                todayRing = Color.parseColor("#F4F6FA"),
            )
        } else {
            Palette(
                isDark = false,
                cardBg = Color.parseColor("#FFFFFF"),
                cardBorder = Color.parseColor("#E3E8F0"),
                textPrimary = Color.parseColor("#0F1115"),
                textMuted = Color.parseColor("#5B6472"),
                textSubtle = Color.parseColor("#8B95A5"),
                pillBg = Color.parseColor("#F1F4F9"),
                dotEmpty = Color.parseColor("#E7ECF3"),
                dotZeroSpend = Color.parseColor("#BBF7D0"),
                good = Color.parseColor("#10B981"),
                warn = Color.parseColor("#F59E0B"),
                over = Color.parseColor("#E11D48"),
                accentBlue = Color.parseColor("#4F7DF3"),
                accentLilac = Color.parseColor("#A855F7"),
                todayRing = Color.parseColor("#0F1115"),
            )
        }
    }

    fun drawCardBackground(canvas: Canvas, w: Float, h: Float, radius: Float, p: Palette) {
        val inset = 2f
        val rect = RectF(inset, inset, w - inset, h - inset)
        val fillPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            style = Paint.Style.FILL
            color = p.cardBg
        }
        canvas.drawRoundRect(rect, radius, radius, fillPaint)

        val borderPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            style = Paint.Style.STROKE
            strokeWidth = 2.5f
            color = p.cardBorder
        }
        canvas.drawRoundRect(rect, radius, radius, borderPaint)
    }

    /**
     * Draws 3 concentric radial progress rings inspired by LeetCode's compact gauge:
     * outer = [outerRatio], middle = [midRatio], inner = [innerRatio].
     */
    fun drawConcentricRings(
        canvas: Canvas,
        cx: Float,
        cy: Float,
        outerRadius: Float,
        strokeWidth: Float,
        gap: Float,
        outerRatio: Float,
        midRatio: Float,
        innerRatio: Float,
        outerColor: Int,
        midColor: Int,
        innerColor: Int,
        isDark: Boolean,
    ) {
        val trackPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            style = Paint.Style.STROKE
            this.strokeWidth = strokeWidth
            strokeCap = Paint.Cap.ROUND
        }
        val arcPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            style = Paint.Style.STROKE
            this.strokeWidth = strokeWidth
            strokeCap = Paint.Cap.ROUND
        }
        val trackAlpha = if (isDark) 52 else 42

        val specs = listOf(
            Triple(outerRadius, outerRatio.coerceIn(0f, 1f), outerColor),
            Triple(outerRadius - (strokeWidth + gap), midRatio.coerceIn(0f, 1f), midColor),
            Triple(outerRadius - 2f * (strokeWidth + gap), innerRatio.coerceIn(0f, 1f), innerColor),
        )

        val oval = RectF()
        for ((r, ratio, color) in specs) {
            if (r <= strokeWidth / 2f) continue
            oval.set(cx - r, cy - r, cx + r, cy + r)
            trackPaint.color = Color.argb(
                trackAlpha,
                Color.red(color),
                Color.green(color),
                Color.blue(color),
            )
            canvas.drawArc(oval, 0f, 360f, false, trackPaint)

            if (ratio > 0f) {
                arcPaint.color = color
                val sweep = (ratio * 360f).coerceAtLeast(10f)
                canvas.drawArc(oval, -90f, sweep, false, arcPaint)
            } else {
                // Draw subtle starting dot so empty rings still look polished like LeetCode
                val dotPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
                    style = Paint.Style.FILL
                    this.color = color
                }
                canvas.drawCircle(cx, cy - r, strokeWidth * 0.44f, dotPaint)
            }
        }
    }

    fun statusDotColor(status: String, p: Palette): Int = when (status) {
        "g" -> p.good
        "w" -> p.warn
        "r" -> p.over
        "n" -> p.dotZeroSpend
        else -> p.dotEmpty
    }

    fun dpToPx(context: Context, dp: Int): Int =
        (dp * context.resources.displayMetrics.density).toInt()
}
