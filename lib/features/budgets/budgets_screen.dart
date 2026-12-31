import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/currency/currency_presets.dart';
import '../../core/theme/openkoin_theme.dart';
import '../../data/providers/database_providers.dart';
import '../../domain/budget_calculator.dart';
import '../../shared/widgets/glass_widgets.dart';
import 'budget_cards.dart';
import 'budget_detail_screen.dart';
import 'budget_sheets.dart';

export 'category_icons.dart';

class BudgetsScreen extends ConsumerWidget {
  const BudgetsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.koinTheme;
    final settings = ref.watch(settingsStreamProvider).valueOrNull;
    final symbol = settings?.currencySymbol ?? '₹';
    final target = settings?.monthlyTarget ?? 25000;
    final categories =
        ref.watch(activeCategoriesProvider).valueOrNull ?? const [];
    final periodTx = ref.watch(periodTransactionsProvider);
    final range = ref.watch(activeBudgetRangeProvider);

    final summary = calculateMonthlySummary(
      monthlyTarget: target,
      categories: categories,
      monthTransactions: periodTx,
    );

    final achievementSaved = summary.buckets
        .where((b) => b.category.rollover && b.remaining > 0)
        .fold<double>(0, (s, b) => s + b.remaining);

    final statusText = summary.unallocated.abs() < 0.01
        ? 'All money planned'
        : summary.unallocated > 0
            ? '${formatMoney(summary.unallocated, symbol)} not set yet'
            : '${formatMoney(summary.unallocated.abs(), symbol)} over target';

    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 4, 18, 130),
      children: [
        BudgetHeaderCard(
          rangeLabel: range.label,
          totalAllocated: summary.totalAllocated,
          target: target,
          statusText: statusText,
          symbol: symbol,
          onAddCategory: () => showBucketSheet(context, ref),
          onQuickSplit: () => showQuickSplitSheet(context, ref, target, symbol),
        ),
        if (achievementSaved > 0) ...[
          const SizedBox(height: 12),
          SavingsAchievementBanner(
            savedAmount: achievementSaved,
            symbol: symbol,
            onTransfer: () => showTransferAchievementSheet(
              context,
              ref,
              achievementSaved,
              symbol,
            ),
          ),
        ],
        const SizedBox(height: 14),
        if (summary.buckets.isEmpty)
          GlassCard(
            borderRadius: 28,
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                Text(
                  'No categories yet',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: t.textPrimary,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Add your own categories (like Food, Fuel, or Rent), or tap Auto-Split above for a quick starter plan.',
                  style: TextStyle(fontSize: 13, color: t.textMuted),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        for (var i = 0; i < summary.buckets.length; i++) ...[
          BudgetBucketCard(
            bucket: summary.buckets[i],
            symbol: symbol,
            cardTint: t.pastelCycle[i % t.pastelCycle.length],
            onTap: () {
              final bucket = summary.buckets[i];
              final tint = t.pastelCycle[i % t.pastelCycle.length];
              Navigator.of(context, rootNavigator: true).push(
                MaterialPageRoute<void>(
                  builder: (_) => BudgetDetailScreen(
                    category: bucket.category,
                    cardTint: tint,
                    onEdit: () => showBucketSheet(
                      context,
                      ref,
                      existing: bucket.category,
                    ),
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 12),
        ],
      ],
    );
  }
}
