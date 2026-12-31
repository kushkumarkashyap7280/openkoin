import 'package:flutter/material.dart';
import '../../core/currency/currency_presets.dart';
import '../../core/theme/openkoin_theme.dart';
import '../../shared/widgets/glass_widgets.dart';

/// Weekly spending status strip with zero fake defaults and zero guilt for
/// days before the user started tracking:
/// - Days before [trackingStartDate] show a soft faded dot (never a dash/warning)
/// - Future days show a calm neutral dot
/// - Unlogged days after start show `−` ("Not logged")
/// - Logged days show Green (Under 80%) • Amber (80–100%) • Red (Over >100%)
///   or a calm ink dot when no spending limit is set yet (`dailyLimit <= 0`).
class HomeWeeklyStrip extends StatelessWidget {
  const HomeWeeklyStrip({
    super.key,
    required this.todayWeekday,
    required this.dailySpend,
    required this.dailyLimit,
    required this.symbol,
    this.streakDays = 0,
    this.trackingStartDate,
    this.referenceDate,
    this.onTapDay,
  });

  final int todayWeekday;
  final Map<int, double> dailySpend;
  final double dailyLimit;
  final String symbol;
  final int streakDays;
  final DateTime? trackingStartDate;
  final DateTime? referenceDate;

  /// Called with weekday index `0` (Monday) .. `6` (Sunday).
  final ValueChanged<int>? onTapDay;

  static const _labels = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  static const _months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];

  @override
  Widget build(BuildContext context) {
    final t = context.koinTheme;
    final ref = referenceDate ?? DateTime.now();
    final today = DateTime(ref.year, ref.month, ref.day);
    final monday = today.subtract(Duration(days: todayWeekday - 1));
    final sunday = monday.add(const Duration(days: 6));
    final startFloor = trackingStartDate == null
        ? null
        : DateTime(
            trackingStartDate!.year,
            trackingStartDate!.month,
            trackingStartDate!.day,
          );
    final startedThisWeek = startFloor != null &&
        !startFloor.isBefore(monday) &&
        !startFloor.isAfter(sunday);
    final startedToday = startFloor != null && startFloor == today;

    return GlassCard(
      borderRadius: 26,
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: List.generate(7, (i) {
              final cellDate = monday.add(Duration(days: i));
              final isFuture = i > (todayWeekday - 1);
              final isBeforeStart =
                  startFloor != null && cellDate.isBefore(startFloor);
              final spent = dailySpend[i] ?? 0;
              final hasLoggedSpend = dailySpend.containsKey(i) && spent > 0;
              final isToday = i == (todayWeekday - 1);

              Color bg;
              Color iconColor;
              IconData icon;
              double iconSize = 16;

              if (isBeforeStart) {
                bg = Colors.transparent;
                iconColor = t.textMuted.withValues(alpha: 0.22);
                icon = Icons.circle;
                iconSize = 4;
              } else if (isFuture || !hasLoggedSpend) {
                bg = Colors.transparent;
                iconColor =
                    t.textMuted.withValues(alpha: isFuture ? 0.35 : 0.65);
                icon = isFuture ? Icons.circle : Icons.remove_rounded;
                iconSize = isFuture ? 4 : 15;
              } else if (dailyLimit <= 0) {
                bg = t.inkStrong;
                iconColor = t.onInk;
                icon = Icons.circle;
                iconSize = 7;
              } else if (spent > dailyLimit) {
                bg = const Color(0xFFE11D48);
                iconColor = Colors.white;
                icon = Icons.priority_high_rounded;
              } else if (spent >= dailyLimit * 0.8) {
                bg = const Color(0xFFF59E0B);
                iconColor = const Color(0xFF0F1115);
                icon = Icons.warning_amber_rounded;
              } else {
                bg = const Color(0xFF10B981);
                iconColor = Colors.white;
                icon = Icons.check_rounded;
              }

              final semanticLabel = isBeforeStart
                  ? '${_labels[i]} (before you started)'
                  : isFuture
                      ? '${_labels[i]} (upcoming)'
                      : hasLoggedSpend
                          ? '${_labels[i]}: ${formatMoney(spent, symbol)} spent'
                          : '${_labels[i]}: not logged';

              return Semantics(
                button: true,
                label: semanticLabel,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: onTapDay == null ? null : () => onTapDay!(i),
                  child: Column(
                    children: [
                      Text(
                        _labels[i],
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight:
                              isToday ? FontWeight.w800 : FontWeight.w500,
                          color: isToday
                              ? t.textPrimary
                              : isBeforeStart
                                  ? t.textMuted.withValues(alpha: 0.45)
                                  : t.textMuted,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Container(
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: bg,
                          border: isBeforeStart
                              ? Border.all(
                                  color: t.textMuted.withValues(alpha: 0.14),
                                  width: 1.0,
                                )
                              : (isFuture || !hasLoggedSpend)
                                  ? Border.all(
                                      color: isToday
                                          ? t.inkStrong
                                          : t.textMuted.withValues(alpha: 0.28),
                                      width: isToday ? 2.0 : 1.2,
                                    )
                                  : (isToday
                                      ? Border.all(
                                          color: t.inkStrong,
                                          width: 2.2,
                                        )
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
          if (startedThisWeek) ...[
            Text(
              startedToday
                  ? 'Started today (${startFloor.day} ${_months[startFloor.month - 1]}) — earlier days are ignored.'
                  : 'Tracking started ${startFloor.day} ${_months[startFloor.month - 1]}.',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: t.textMuted,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
          ],
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 10,
            runSpacing: 6,
            children: [
              const _LegendDot(Color(0xFF10B981), 'Good'),
              const _LegendDot(Color(0xFFF59E0B), 'Near'),
              const _LegendDot(Color(0xFFE11D48), 'Over'),
              const _LegendDot(Color(0xFFCBD5E1), 'Not logged'),
              if (streakDays >= 2)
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
      mainAxisSize: MainAxisSize.min,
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
