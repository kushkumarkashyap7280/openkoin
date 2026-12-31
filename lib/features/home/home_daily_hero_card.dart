import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../core/currency/currency_presets.dart';
import '../../core/theme/openkoin_theme.dart';

class HomeDailyHeroCard extends StatelessWidget {
  const HomeDailyHeroCard({
    super.key,
    required this.dailyLeft,
    required this.todayIncome,
    required this.todaySpent,
    required this.todayRatio,
    required this.spendableLeft,
    required this.periodLabel,
    required this.daysLeft,
    required this.symbol,
    required this.onAddIncome,
    required this.onAddExpense,
    this.hasTarget = true,
    this.onTapDetails,
  });

  final double dailyLeft;
  final double todayIncome;
  final double todaySpent;
  final double todayRatio;
  final double spendableLeft;
  final String periodLabel;
  final int daysLeft;
  final String symbol;
  final bool hasTarget;
  final VoidCallback onAddIncome;
  final VoidCallback onAddExpense;
  final VoidCallback? onTapDetails;

  @override
  Widget build(BuildContext context) {
    final t = context.koinTheme;
    return Container(
      decoration: BoxDecoration(
        color: t.pastelBlue,
        borderRadius: BorderRadius.circular(32),
        boxShadow: [
          BoxShadow(
            color: t.pastelBlue.withValues(alpha: 0.36),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(32),
        child: Stack(
          children: [
            Positioned(
              right: -28,
              bottom: -36,
              child: Container(
                width: 120,
                height: 120,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: t.onHero.withValues(alpha: 0.14),
                    width: 2,
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(22),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: onTapDetails,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Flexible(
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 13,
                                  vertical: 7,
                                ),
                                decoration: BoxDecoration(
                                  color: (hasTarget && spendableLeft < 0)
                                      ? t.negative
                                      : t.inkStrong,
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  !hasTarget
                                      ? 'No limit set • Tap to set'
                                      : spendableLeft >= 0
                                          ? '$periodLabel: ${formatMoney(spendableLeft, symbol)} left • ${daysLeft}d'
                                          : '$periodLabel: ${formatMoney(spendableLeft.abs(), symbol)} over • ${daysLeft}d',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w700,
                                    color: (hasTarget && spendableLeft < 0)
                                        ? Colors.white
                                        : t.onInk,
                                  ),
                                ),
                              ),
                            ),
                            if (hasTarget) ...[
                              const SizedBox(width: 10),
                              SizedBox(
                                width: 52,
                                height: 52,
                                child: CustomPaint(
                                  painter: _MiniRingPainter(
                                    ratio: todayRatio,
                                    color:
                                        dailyLeft < 0 ? t.negative : t.onHero,
                                    track: t.onHero.withValues(alpha: 0.22),
                                  ),
                                  child: Center(
                                    child: Text(
                                      '${(todayRatio * 100).round()}%',
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w800,
                                        color: t.onHero,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Text(
                              !hasTarget
                                  ? 'Spent Today'
                                  : dailyLeft >= 0
                                      ? 'Left Today'
                                      : 'Over Today',
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w700,
                                color: t.onHero.withValues(alpha: 0.78),
                              ),
                            ),
                            if (onTapDetails != null) ...[
                              const SizedBox(width: 4),
                              Icon(
                                Icons.info_outline_rounded,
                                size: 15,
                                color: t.onHero.withValues(alpha: 0.65),
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 2),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Text(
                            formatMoney(
                              hasTarget ? dailyLeft.abs() : todaySpent,
                              symbol,
                            ),
                            style: TextStyle(
                              fontSize: 38,
                              fontWeight: FontWeight.w900,
                              letterSpacing: -1.1,
                              color: (hasTarget && dailyLeft < 0)
                                  ? t.negative
                                  : t.onHero,
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            _HeroTinyStat(
                              label: 'Got',
                              value: formatMoney(todayIncome, symbol),
                              color: const Color(0xFF059669),
                            ),
                            const SizedBox(width: 8),
                            _HeroTinyStat(
                              label: 'Spent',
                              value: formatMoney(todaySpent, symbol),
                              color: const Color(0xFFE11D48),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: FilledButton.icon(
                          key: const Key('home_add_income_button'),
                          style: FilledButton.styleFrom(
                            backgroundColor: const Color(0xFF059669),
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            shape: const StadiumBorder(),
                          ),
                          onPressed: onAddIncome,
                          icon: const Icon(Icons.add_rounded, size: 18),
                          label: const Text(
                            'Got Money',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: FilledButton.icon(
                          key: const Key('home_add_expense_button'),
                          style: FilledButton.styleFrom(
                            backgroundColor: t.inkStrong,
                            foregroundColor: t.onInk,
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            shape: const StadiumBorder(),
                          ),
                          onPressed: onAddExpense,
                          icon: const Icon(Icons.remove_rounded, size: 18),
                          label: const Text(
                            'Spent',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HeroTinyStat extends StatelessWidget {
  const _HeroTinyStat({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final t = context.koinTheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
      decoration: BoxDecoration(
        color: t.isDark
            ? const Color(0xE00B0E14)
            : Colors.white.withValues(alpha: 0.72),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(shape: BoxShape.circle, color: color),
          ),
          const SizedBox(width: 6),
          Text(
            '$label $value',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

class _MiniRingPainter extends CustomPainter {
  const _MiniRingPainter({
    required this.ratio,
    required this.color,
    required this.track,
  });

  final double ratio;
  final Color color;
  final Color track;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 4;
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = track
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4.5,
    );
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      math.pi * 2 * ratio.clamp(0.0, 1.0),
      false,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4.5
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(covariant _MiniRingPainter old) =>
      old.ratio != ratio || old.color != color;
}
