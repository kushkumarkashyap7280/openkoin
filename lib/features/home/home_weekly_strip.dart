import 'package:flutter/material.dart';
import '../../core/currency/currency_presets.dart';
import '../../core/theme/openkoin_theme.dart';
import '../../shared/widgets/glass_widgets.dart';

/// Weekly spending status strip: Green (Under) • Yellow (80-100%) • Red (Over >100%).
/// Tap any day circle to show what you spent that day.
class HomeWeeklyStrip extends StatefulWidget {
  const HomeWeeklyStrip({
    super.key,
    required this.todayWeekday,
    required this.dailySpend,
    required this.dailyLimit,
    required this.symbol,
  });

  final int todayWeekday;
  final Map<int, double> dailySpend;
  final double dailyLimit;
  final String symbol;

  @override
  State<HomeWeeklyStrip> createState() => _HomeWeeklyStripState();
}

class _HomeWeeklyStripState extends State<HomeWeeklyStrip> {
  static const _labels = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  int? _selectedDay;

  @override
  Widget build(BuildContext context) {
    final t = context.koinTheme;
    final sel = _selectedDay;

    return GlassCard(
      borderRadius: 26,
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: List.generate(7, (i) {
              final isFuture = i > (widget.todayWeekday - 1);
              final spent = widget.dailySpend[i] ?? 0;

              Color bg;
              Color iconColor;
              IconData icon;
              if (isFuture) {
                bg = Colors.transparent;
                iconColor = t.textMuted.withValues(alpha: 0.35);
                icon = Icons.circle;
              } else if (spent > widget.dailyLimit && widget.dailyLimit > 0) {
                bg = const Color(0xFFE11D48);
                iconColor = Colors.white;
                icon = Icons.priority_high_rounded;
              } else if (spent >= widget.dailyLimit * 0.8 &&
                  widget.dailyLimit > 0) {
                bg = const Color(0xFFF59E0B);
                iconColor = const Color(0xFF0F1115);
                icon = Icons.warning_amber_rounded;
              } else {
                bg = const Color(0xFF10B981);
                iconColor = Colors.white;
                icon = Icons.check_rounded;
              }

              final isToday = i == (widget.todayWeekday - 1);
              final isSelected = sel == i;
              return GestureDetector(
                onTap: () => setState(
                  () => _selectedDay = isSelected ? null : i,
                ),
                child: Column(
                  children: [
                    Text(
                      _labels[i],
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: (isToday || isSelected)
                            ? FontWeight.w800
                            : FontWeight.w500,
                        color: (isToday || isSelected)
                            ? t.textPrimary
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
                        border: isFuture
                            ? Border.all(
                                color: t.textMuted.withValues(alpha: 0.3),
                                width: 1.3,
                              )
                            : ((isToday || isSelected)
                                ? Border.all(color: t.inkStrong, width: 2.2)
                                : null),
                      ),
                      child: Icon(
                        icon,
                        size: isFuture ? 4 : 16,
                        color: iconColor,
                      ),
                    ),
                  ],
                ),
              );
            }),
          ),
          const SizedBox(height: 10),
          if (sel != null)
            Text(
              '${_labels[sel]}: ${formatMoney(widget.dailySpend[sel] ?? 0, widget.symbol)} spent',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: t.textPrimary,
              ),
            )
          else
            const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _LegendDot(Color(0xFF10B981), 'Good'),
                SizedBox(width: 14),
                _LegendDot(Color(0xFFF59E0B), 'Near limit'),
                SizedBox(width: 14),
                _LegendDot(Color(0xFFE11D48), 'Over'),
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
        const SizedBox(width: 5),
        Text(
          label,
          style: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: Color(0xFF5F6675),
          ),
        ),
      ],
    );
  }
}
