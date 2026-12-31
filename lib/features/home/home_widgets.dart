import 'package:flutter/material.dart';
import '../../core/currency/currency_presets.dart';
import '../../core/theme/openkoin_theme.dart';
import '../../data/database/app_database.dart';
import '../../shared/widgets/glass_widgets.dart';
import '../budgets/category_icons.dart';

class HomePastelStatCard extends StatelessWidget {
  const HomePastelStatCard({
    super.key,
    required this.background,
    required this.ink,
    required this.badgeBg,
    required this.badgeFg,
    required this.icon,
    required this.title,
    required this.value,
    required this.caption,
    this.onTap,
  });

  final Color background;
  final Color ink;
  final Color badgeBg;
  final Color badgeFg;
  final IconData icon;
  final String title;
  final String value;
  final String caption;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(28),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration:
                      BoxDecoration(shape: BoxShape.circle, color: badgeBg),
                  child: Icon(icon, size: 18, color: badgeFg),
                ),
                if (onTap != null)
                  Icon(
                    Icons.chevron_right_rounded,
                    size: 18,
                    color: ink.withValues(alpha: 0.65),
                  ),
              ],
            ),
            const SizedBox(height: 14),
            Text(
              value,
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w900,
                color: ink,
                letterSpacing: -0.5,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              title,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: ink,
              ),
            ),
            Text(
              caption,
              style: TextStyle(fontSize: 11, color: ink.withValues(alpha: 0.72)),
            ),
          ],
        ),
      ),
    );
  }
}

/// Clean transaction row: no inline delete/edit buttons.
/// Tap opens TransactionDetailScreen. Green = Got, Red = Spent.
class HomeTransactionTile extends StatelessWidget {
  const HomeTransactionTile({
    super.key,
    required this.tx,
    required this.category,
    required this.symbol,
    required this.attachmentCount,
    required this.onTap,
    this.onRepeat,
  });

  final Transaction tx;
  final Category? category;
  final String symbol;
  final int attachmentCount;
  final VoidCallback onTap;
  final VoidCallback? onRepeat;

  @override
  Widget build(BuildContext context) {
    final t = context.koinTheme;
    final isIncome = tx.type == 'income';
    final amountColor =
        isIncome ? const Color(0xFF059669) : const Color(0xFFE11D48);
    final title = tx.note.isNotEmpty
        ? tx.note
        : (category?.name ?? (isIncome ? 'Money Received' : 'Expense'));
    final attachNote = attachmentCount > 0 ? ' • 📎 $attachmentCount' : '';
    final subtitle =
        '${category?.name ?? (isIncome ? 'Income' : 'General')} • ${tx.paymentMode}$attachNote';

    return GlassCard(
      borderRadius: 24,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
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
                size: 20,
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
                size: 20,
                color: amountColor,
              ),
            ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 15,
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
                  fontSize: 15,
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
          if (onRepeat != null) ...[
            const SizedBox(width: 6),
            GestureDetector(
              onTap: onRepeat,
              behavior: HitTestBehavior.opaque,
              child: Tooltip(
                message: 'Repeat for today',
                child: Container(
                  width: 30,
                  height: 30,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: const Color(0xFFF1F3F8),
                  ),
                  child: Icon(
                    Icons.replay_rounded,
                    size: 16,
                    color: t.textPrimary,
                  ),
                ),
              ),
            ),
          ] else ...[
            const SizedBox(width: 4),
            Icon(Icons.chevron_right_rounded, size: 18, color: t.textMuted),
          ],
        ],
      ),
    );
  }
}
