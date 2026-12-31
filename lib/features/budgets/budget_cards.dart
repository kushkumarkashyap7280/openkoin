import 'package:flutter/material.dart';
import '../../core/currency/currency_presets.dart';
import '../../core/theme/openkoin_theme.dart';
import '../../domain/budget_calculator.dart';
import 'category_icons.dart';

class BudgetHeaderCard extends StatelessWidget {
  const BudgetHeaderCard({
    super.key,
    required this.rangeLabel,
    required this.totalAllocated,
    required this.target,
    required this.statusText,
    required this.symbol,
    required this.onAddCategory,
    required this.onQuickSplit,
  });

  final String rangeLabel;
  final double totalAllocated;
  final double target;
  final String statusText;
  final String symbol;
  final VoidCallback onAddCategory;
  final VoidCallback onQuickSplit;

  @override
  Widget build(BuildContext context) {
    final t = context.koinTheme;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: t.pastelBlue,
        borderRadius: BorderRadius.circular(30),
        boxShadow: [
          BoxShadow(
            color: t.pastelBlue.withValues(alpha: 0.35),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Monthly Limits ($rangeLabel)',
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: t.onHero.withValues(alpha: 0.78),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '${formatMoney(totalAllocated, symbol)} / ${formatMoney(target, symbol)}',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w900,
              color: t.onHero,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            statusText,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: t.onHero.withValues(alpha: 0.8),
            ),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              GestureDetector(
                onTap: onAddCategory,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 11,
                  ),
                  decoration: BoxDecoration(
                    color: t.inkStrong,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.add_rounded, size: 18, color: t.onInk),
                      const SizedBox(width: 6),
                      Text(
                        'Add Category',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: t.onInk,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              GestureDetector(
                onTap: onQuickSplit,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 11,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.72),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.tune_rounded,
                        size: 16,
                        color: t.onHero,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        'Auto-Split',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: t.onHero,
                        ),
                      ),
                    ],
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

class SavingsAchievementBanner extends StatelessWidget {
  const SavingsAchievementBanner({
    super.key,
    required this.savedAmount,
    required this.symbol,
    required this.onTransfer,
  });

  final double savedAmount;
  final String symbol;
  final VoidCallback onTransfer;

  @override
  Widget build(BuildContext context) {
    final t = context.koinTheme;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: t.pastelMint,
        borderRadius: BorderRadius.circular(26),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: t.inkStrong,
            ),
            child: Icon(Icons.savings_rounded, size: 20, color: t.onInk),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Extra Saved',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: t.onHero.withValues(alpha: 0.78),
                  ),
                ),
                Text(
                  formatMoney(savedAmount, symbol),
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                    color: t.onHero,
                  ),
                ),
              ],
            ),
          ),
          GestureDetector(
            onTap: onTransfer,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
              decoration: BoxDecoration(
                color: t.inkStrong,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                'Move to Savings',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: t.onInk,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class BudgetBucketCard extends StatelessWidget {
  const BudgetBucketCard({
    super.key,
    required this.bucket,
    required this.symbol,
    required this.cardTint,
    required this.onTap,
  });

  final BucketProgress bucket;
  final String symbol;
  final Color cardTint;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.koinTheme;
    final ink = t.onHero;
    final isOver = bucket.remaining < 0;
    final leftLabel = isOver
        ? '${formatMoney(bucket.remaining.abs(), symbol)} over'
        : '${formatMoney(bucket.remaining, symbol)} left';

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: cardTint,
          borderRadius: BorderRadius.circular(28),
          boxShadow: [
            BoxShadow(
              color: cardTint.withValues(alpha: 0.30),
              blurRadius: 14,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Column(
          children: [
            Row(
              children: [
                CategoryBadge(
                  name: bucket.category.name,
                  colorHex: bucket.category.colorHex,
                  size: 42,
                  fallbackColor: t.inkStrong,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        bucket.category.name,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: ink,
                        ),
                      ),
                      Text(
                        leftLabel,
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: isOver
                              ? t.negative
                              : ink.withValues(alpha: 0.8),
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: ink.withValues(alpha: 0.32),
                      width: 1.5,
                    ),
                  ),
                  child: Text(
                    '${(bucket.ratio * 100).round()}%',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w800,
                      color: ink,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: LinearProgressIndicator(
                value: bucket.clampedRatio,
                minHeight: 8,
                backgroundColor: ink.withValues(alpha: 0.16),
                valueColor: AlwaysStoppedAnimation<Color>(
                  isOver ? t.negative : t.inkStrong,
                ),
              ),
            ),
            const SizedBox(height: 9),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '${formatMoney(bucket.spent, symbol)} spent',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: ink.withValues(alpha: 0.8),
                  ),
                ),
                Text(
                  'Limit ${formatMoney(bucket.effectiveLimit, symbol)}',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: ink.withValues(alpha: 0.8),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class BudgetPresetCard extends StatelessWidget {
  const BudgetPresetCard({
    super.key,
    required this.preset,
    required this.target,
    required this.symbol,
    required this.tint,
    required this.onApply,
  });

  final BudgetSplitPreset preset;
  final double target;
  final String symbol;
  final Color tint;
  final VoidCallback onApply;

  @override
  Widget build(BuildContext context) {
    final t = context.koinTheme;
    final ink = t.onHero;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: tint,
        borderRadius: BorderRadius.circular(26),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            preset.title,
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w900,
              color: ink,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            preset.subtitle,
            style: TextStyle(
              fontSize: 12,
              color: ink.withValues(alpha: 0.78),
            ),
          ),
          const SizedBox(height: 12),
          for (final slice in preset.slices)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                children: [
                  Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: categoryColorFromHex(slice.colorHex, t.inkStrong),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      slice.name,
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color: ink,
                      ),
                    ),
                  ),
                  Text(
                    '${slice.percent.toStringAsFixed(0)}% • ${formatMoney(target * slice.percent / 100, symbol)}',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: ink,
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: t.inkStrong,
                foregroundColor: t.onInk,
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: const StadiumBorder(),
              ),
              onPressed: onApply,
              child: const Text(
                'Use This Plan',
                style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
