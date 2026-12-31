import 'package:flutter/material.dart';
import '../../core/currency/currency_presets.dart';
import '../../core/theme/openkoin_theme.dart';
import '../../shared/widgets/glass_widgets.dart';

/// Weekly spending status strip with zero fake defaults:
/// - Future / unlogged days show a calm neutral dot (never a fake green tick)
/// - Logged days show Green (Under 80%) • Amber (80–100%) • Red (Over >100%)
/// Tap any day circle to open full details for that day.
class HomeWeeklyStrip extends StatelessWidget {
  const HomeWeeklyStrip({
    super.key,
    required this.todayWeekday,
    required this.dailySpend,
    required this.dailyLimit,
    required this.symbol,
    this.streakDays = 0,
    this.onTapDay,
  });

  final int todayWeekday;
  final Map<int, double> dailySpend;
  final double dailyLimit;
  final String symbol;
  final int streakDays;

  /// Called with weekday index `0` (Monday) .. `6` (Sunday).
  final ValueChanged<int>? onTapDay;

  static const _labels = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

  @override
  Widget build(BuildContext context) {
    final t = context.koinTheme;

    return GlassCard(
      borderRadius: 26,
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: List.generate(7, (i) {
              final isFuture = i > (todayWeekday - 1);
              final spent = dailySpend[i] ?? 0;
              final hasLoggedSpend = dailySpend.containsKey(i) && spent > 0;
              final isToday = i == (todayWeekday - 1);

              Color bg;
              Color iconColor;
              IconData icon;
              double iconSize = 16;

              if (isFuture || !hasLoggedSpend) {
                bg = Colors.transparent;
                iconColor = t.textMuted.withValues(alpha: isFuture ? 0.35 : 0.65);
                icon = isFuture ? Icons.circle : Icons.remove_rounded;
                iconSize = isFuture ? 4 : 15;
              } else if (spent > dailyLimit && dailyLimit > 0) {
                bg = const Color(0xFFE11D48);
                iconColor = Colors.white;
                icon = Icons.priority_high_rounded;
              } else if (spent >= dailyLimit * 0.8 && dailyLimit > 0) {
                bg = const Color(0xFFF59E0B);
                iconColor = const Color(0xFF0F1115);
                icon = Icons.warning_amber_rounded;
              } else {
                bg = const Color(0xFF10B981);
                iconColor = Colors.white;
                icon = Icons.check_rounded;
              }

              return Semantics(
                button: true,
                label: isFuture
                    ? '${_labels[i]} (upcoming)'
                    : hasLoggedSpend
                        ? '${_labels[i]}: ${formatMoney(spent, symbol)} spent'
                        : '${_labels[i]}: no spending logged',
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: onTapDay == null ? null : () => onTapDay!(i),
                  child: Column(
                    children: [
                      Text(
                        _labels[i],
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: isToday ? FontWeight.w800 : FontWeight.w500,
                          color: isToday ? t.textPrimary : t.textMuted,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Container(
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: bg,
                          border: (isFuture || !hasLoggedSpend)
                              ? Border.all(
                                  color: isToday
                                      ? t.inkStrong
                                      : t.textMuted.withValues(alpha: 0.28),
                                  width: isToday ? 2.0 : 1.2,
                                )
                              : (isToday
                                  ? Border.all(color: t.inkStrong, width: 2.2)
                                  : null),
                        ),
                        child: Icon(
                          icon,
                          size: iconSize,
                          color: iconColor,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const _LegendDot(Color(0xFF10B981), 'Good'),
              const SizedBox(width: 10),
              const _LegendDot(Color(0xFFF59E0B), 'Near'),
              const SizedBox(width: 10),
              const _LegendDot(Color(0xFFE11D48), 'Over'),
              const SizedBox(width: 10),
              const _LegendDot(Color(0xFFCBD5E1), 'No data'),
              if (streakDays >= 2) ...[
                const SizedBox(width: 10),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: t.inkStrong,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    '${streakDays}d streak',
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      color: t.onInk,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot(this.color, this.label);

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(shape: BoxShape.circle, color: color),
        ),
        const SizedBox(width: 4),
        Text(
          label,
          style: const TextStyle(
            fontSize: 10.5,
            fontWeight: FontWeight.w600,
            color: Color(0xFF5F6675),
          ),
        ),
      ],
    );
  }
}
