import 'package:flutter/material.dart';
import '../../core/currency/currency_presets.dart';
import '../../core/theme/openkoin_theme.dart';
import '../../data/database/app_database.dart';
import '../../shared/widgets/glass_widgets.dart';
import '../budgets/category_icons.dart';

class TxFilterPill extends StatelessWidget {
  const TxFilterPill({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.koinTheme;
    return Padding(
      padding: const EdgeInsets.only(right: 7),
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: selected ? t.inkStrong : Colors.white,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: selected ? Colors.transparent : t.glassBorder,
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: selected ? t.onInk : t.textPrimary,
            ),
          ),
        ),
      ),
    );
  }
}

class TxSummaryStrip extends StatelessWidget {
  const TxSummaryStrip({
    super.key,
    required this.itemCount,
    required this.totalSpent,
    required this.totalIncome,
    required this.symbol,
    required this.hasActiveFilters,
    required this.onClear,
  });

  final int itemCount;
  final double totalSpent;
  final double totalIncome;
  final String symbol;
  final bool hasActiveFilters;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final t = context.koinTheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
      decoration: BoxDecoration(
        color: t.pastelBlue.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              '$itemCount items',
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w800,
                color: t.onHero,
              ),
            ),
          ),
          Text(
            '-${formatMoney(totalSpent, symbol)}',
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w800,
              color: Color(0xFFE11D48),
            ),
          ),
          const SizedBox(width: 10),
          Text(
            '+${formatMoney(totalIncome, symbol)}',
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w800,
              color: Color(0xFF059669),
            ),
          ),
          if (hasActiveFilters) ...[
            const SizedBox(width: 10),
            GestureDetector(
              onTap: onClear,
              child: Text(
                'Clear',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: t.inkStrong,
                  decoration: TextDecoration.underline,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class TxHistoryTile extends StatelessWidget {
  const TxHistoryTile({
    super.key,
    required this.tx,
    required this.category,
    required this.symbol,
    required this.attachmentCount,
    required this.onTap,
  });

  final Transaction tx;
  final Category? category;
  final String symbol;
  final int attachmentCount;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.koinTheme;
    final isIncome = tx.type == 'income';
    final amountColor =
        isIncome ? const Color(0xFF059669) : const Color(0xFFE11D48);
    final title = tx.note.isNotEmpty
        ? tx.note
        : (category?.name ?? (isIncome ? 'Money Received' : 'Expense'));
    final subtitle =
        '${category?.name ?? (isIncome ? 'Income' : 'General')} • ${tx.paymentMode}${attachmentCount > 0 ? ' • 📎 $attachmentCount' : ''}';

    return GlassCard(
      borderRadius: 24,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
      onTap: onTap,
      child: Row(
        children: [
          if (isIncome)
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: amountColor.withValues(alpha: 0.14),
              ),
              child: Icon(
                Icons.south_west_rounded,
                size: 19,
                color: amountColor,
              ),
            )
          else if (category != null)
            CategoryBadge(
              name: category!.name,
              colorHex: category!.colorHex,
              size: 42,
              fallbackColor: amountColor,
            )
          else
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: amountColor.withValues(alpha: 0.14),
              ),
              child: Icon(
                Icons.north_east_rounded,
                size: 19,
                color: amountColor,
              ),
            ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: TextStyle(fontSize: 12, color: t.textMuted),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '${isIncome ? '+' : '-'}${formatMoney(tx.amount, symbol)}',
                style: TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w800,
                  color: amountColor,
                ),
              ),
              Text(
                isIncome ? 'Got' : 'Spent',
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w600,
                  color: amountColor.withValues(alpha: 0.8),
                ),
              ),
            ],
          ),
          const SizedBox(width: 4),
          Icon(Icons.chevron_right_rounded, size: 18, color: t.textMuted),
        ],
      ),
    );
  }
}

class TxEmptyState extends StatelessWidget {
  const TxEmptyState({super.key, required this.hasActiveFilters});

  final bool hasActiveFilters;

  @override
  Widget build(BuildContext context) {
    final t = context.koinTheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: GlassCard(
          borderRadius: 26,
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.receipt_long_rounded, size: 36, color: t.textMuted),
              const SizedBox(height: 10),
              const Text(
                'No transactions found',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 4),
              Text(
                hasActiveFilters
                    ? 'Try clearing filters or changing your search.'
                    : 'Tap + below to add your first expense or income.',
                style: TextStyle(fontSize: 13, color: t.textMuted),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
