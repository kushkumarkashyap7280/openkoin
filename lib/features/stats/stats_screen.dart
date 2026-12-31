import 'dart:math' as math;
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/currency/currency_presets.dart';
import '../../core/theme/openkoin_theme.dart';
import '../../data/database/app_database.dart';
import '../../data/providers/database_providers.dart';
import '../../domain/analytics_service.dart';
import '../../domain/budget_calculator.dart';
import '../../domain/budget_period.dart';
import '../../shared/widgets/glass_widgets.dart';
import '../budgets/category_icons.dart';
import '../home/home_widgets.dart';
import '../transactions/transaction_detail_screen.dart';

class StatsScreen extends ConsumerStatefulWidget {
  const StatsScreen({super.key});

  @override
  ConsumerState<StatsScreen> createState() => _StatsScreenState();
}

class _StatsScreenState extends ConsumerState<StatsScreen> {
  String _rangeFilter = 'This Period';

  void _showEntriesSheet(
    BuildContext context, {
    required String title,
    required List<Transaction> entries,
    required Map<int, Category> categoryById,
    required String symbol,
  }) {
    final t = context.koinTheme;
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      backgroundColor: const Color(0xFFFAFBFD),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.sizeOf(ctx).height * 0.65,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        title,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Text(
                      '${entries.length} ${entries.length == 1 ? 'entry' : 'entries'}',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: t.textMuted,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                if (entries.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    child: Text(
                      'No entries found for this filter.',
                      style: TextStyle(fontSize: 13.5, color: t.textMuted),
                    ),
                  )
                else
                  Flexible(
                    child: ListView.separated(
                      shrinkWrap: true,
                      itemCount: entries.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 8),
                      itemBuilder: (_, i) {
                        final tx = entries[i];
                        return HomeTransactionTile(
                          tx: tx,
                          category: categoryById[tx.categoryId],
                          symbol: symbol,
                          attachmentCount: 0,
                          onTap: () {
                            Navigator.of(ctx).pop();
                            Navigator.of(context, rootNavigator: true).push(
                              MaterialPageRoute<void>(
                                builder: (_) =>
                                    TransactionDetailScreen(transaction: tx),
                              ),
                            );
                          },
                        );
                      },
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = context.koinTheme;
    final symbol = ref.watch(currencySymbolProvider);
    final settings = ref.watch(settingsStreamProvider).valueOrNull;
    final target = settings?.monthlyTarget ?? 25000;
    final range = ref.watch(activeBudgetRangeProvider);
    final periodConfig = ref.watch(budgetPeriodProvider);
    final categories =
        ref.watch(activeCategoriesProvider).valueOrNull ?? const [];
    final periodTx = ref.watch(periodTransactionsProvider);
    final allTx = ref.watch(allTransactionsProvider).valueOrNull ?? const [];
    final bills = ref.watch(recurringBillsProvider).valueOrNull ?? const [];

    final now = DateTime.now();
    final categoryById = {for (final c in categories) c.id: c};
    final List<Transaction> selectedTx = switch (_rangeFilter) {
      'This Month' => allTx
          .where((tx) => tx.date.year == now.year && tx.date.month == now.month)
          .toList(),
      'Last Month' => () {
          final lmStart = DateTime(now.year, now.month - 1, 1);
          final lmEnd = DateTime(now.year, now.month, 0, 23, 59, 59);
          return allTx
              .where((tx) =>
                  !tx.date.isBefore(lmStart) && !tx.date.isAfter(lmEnd))
              .toList();
        }(),
      'All Time' => allTx,
      _ => periodTx,
    };

    final monthKey = '${now.year}-${now.month.toString().padLeft(2, '0')}';
    final unpaidBillsTotal = computeUnpaidBillsTotal(bills, monthKey);
    final safeDaily = computeSpendableDailyLimit(
      target: target,
      unpaidBillsTotal: unpaidBillsTotal,
      totalDays: range.totalDays,
    );

    final isMonthly = periodConfig.mode == BudgetPeriodMode.monthly;
    final prevStart = DateTime(range.start.year, range.start.month - 1, 1);
    final prevEnd = DateTime(range.start.year, range.start.month, 0, 23, 59, 59);
    final List<Transaction> prevTx = isMonthly && _rangeFilter == 'This Period'
        ? allTx
            .where((tx) =>
                !tx.date.isBefore(prevStart) && !tx.date.isAfter(prevEnd))
            .toList()
        : const <Transaction>[];

    final today = DateTime(now.year, now.month, now.day);
    final elapsedDays = today.isBefore(range.start)
        ? 0
        : (today.isAfter(range.end)
            ? range.totalDays
            : today.difference(range.start).inDays + 1);

    final snapshot = buildAnalyticsSnapshot(
      categories: categories,
      transactions: selectedTx,
      previousTransactions: prevTx,
      hasPreviousPeriod: isMonthly && _rangeFilter == 'This Period' && prevTx.isNotEmpty,
      elapsedDays: elapsedDays,
    );

    final fallbackColors = [
      t.inkStrong,
      t.accent,
      t.positive,
      t.warning,
      t.negative,
      t.textMuted,
    ];
    Color colorForSlice(int i, CategorySlice s) {
      final fallback = fallbackColors[i % fallbackColors.length];
      return s.colorHex != null
          ? categoryColorFromHex(s.colorHex!, fallback)
          : fallback;
    }

    final maxWeek =
        snapshot.weeklySpend.fold<double>(1, (a, b) => math.max(a, b));
    final targetRatio =
        target <= 0 ? 0.0 : (snapshot.totalExpense / target).clamp(0.0, 1.0);
    final delta = snapshot.expenseDelta;

    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 6, 18, 130),
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (final opt in const [
                'This Period',
                'This Month',
                'Last Month',
                'All Time',
              ])
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: GestureDetector(
                    onTap: () => setState(() => _rangeFilter = opt),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 160),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: _rangeFilter == opt
                            ? t.inkStrong
                            : Colors.white,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: _rangeFilter == opt
                              ? t.inkStrong
                              : const Color(0xFF0F172A).withValues(alpha: 0.10),
                        ),
                      ),
                      child: Text(
                        opt,
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: _rangeFilter == opt ? t.onInk : t.textPrimary,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        // Top Pastel Summary Banner (tap for details)
        Row(
          children: [
            Expanded(
              child: GestureDetector(
                onTap: () => _showEntriesSheet(
                  context,
                  title: 'Spent ($_rangeFilter)',
                  entries: selectedTx.where((tx) => tx.type != 'income').toList(),
                  categoryById: categoryById,
                  symbol: symbol,
                ),
                child: Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: t.pastelOrange,
                    borderRadius: BorderRadius.circular(26),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Spent',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: t.onHero.withValues(alpha: 0.78),
                        ),
                      ),
                      const SizedBox(height: 4),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          formatMoney(snapshot.totalExpense, symbol),
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w900,
                            color: t.onHero,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: GestureDetector(
                onTap: () => _showEntriesSheet(
                  context,
                  title: 'Got Money ($_rangeFilter)',
                  entries: selectedTx.where((tx) => tx.type == 'income').toList(),
                  categoryById: categoryById,
                  symbol: symbol,
                ),
                child: Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: t.pastelMint,
                    borderRadius: BorderRadius.circular(26),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Got Money',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: t.onHero.withValues(alpha: 0.78),
                        ),
                      ),
                      const SizedBox(height: 4),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          formatMoney(snapshot.totalIncome, symbol),
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w900,
                            color: t.onHero,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),

        // Target vs Spend + Daily Pace + Net Saved + MoM Trend
        GlassCard(
          borderRadius: 28,
          strong: true,
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Budget Pace',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                  ),
                  Text(
                    '${(targetRatio * 100).round()}% of ${formatMoney(target, symbol)}',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: snapshot.totalExpense > target
                          ? t.negative
                          : t.textMuted,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: LinearProgressIndicator(
                  value: targetRatio,
                  minHeight: 10,
                  backgroundColor: t.trackColor,
                  valueColor: AlwaysStoppedAnimation<Color>(
                    snapshot.totalExpense > target ? t.negative : t.inkStrong,
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: _StatPillMetric(
                      label: 'Avg / Day',
                      value: formatMoney(snapshot.dailyAverage, symbol),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _StatPillMetric(
                      label: 'Safe / Day',
                      value: formatMoney(safeDaily, symbol),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _StatPillMetric(
                      label: snapshot.netSaved >= 0 ? 'Net Saved' : 'Net Over',
                      value: formatMoney(snapshot.netSaved.abs(), symbol),
                      valueColor:
                          snapshot.netSaved >= 0 ? t.positive : t.negative,
                    ),
                  ),
                ],
              ),
              if (delta != null) ...[
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                  decoration: BoxDecoration(
                    color: delta <= 0
                        ? t.pastelMint.withValues(alpha: 0.45)
                        : t.pastelOrange.withValues(alpha: 0.42),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        delta <= 0
                            ? Icons.trending_down_rounded
                            : Icons.trending_up_rounded,
                        size: 17,
                        color: delta <= 0 ? t.positive : t.negative,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          delta == 0
                              ? 'Same spending as last month.'
                              : delta < 0
                                  ? '${formatMoney(delta.abs(), symbol)} less than last month.'
                                  : '${formatMoney(delta, symbol)} more than last month.',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: t.textPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 14),

        GlassCard(
          borderRadius: 28,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Category Breakdown',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                  ),
                  Text(
                    range.label,
                    style: TextStyle(fontSize: 11.5, color: t.textMuted),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              if (snapshot.categorySlices.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  child: Text(
                    'Add expenses to see your live spending breakdown.',
                    style: TextStyle(fontSize: 13, color: t.textMuted),
                  ),
                )
              else
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    SizedBox(
                      width: 120,
                      height: 120,
                      child: PieChart(
                        PieChartData(
                          centerSpaceRadius: 34,
                          sectionsSpace: 3,
                          sections: [
                            for (var i = 0;
                                i < snapshot.categorySlices.length;
                                i++)
                              PieChartSectionData(
                                value: snapshot.categorySlices[i].amount,
                                color: colorForSlice(
                                  i,
                                  snapshot.categorySlices[i],
                                ),
                                radius: 22,
                                showTitle: false,
                              ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        children: [
                          for (var i = 0;
                              i < snapshot.categorySlices.take(5).length;
                              i++)
                            InkWell(
                              borderRadius: BorderRadius.circular(10),
                              onTap: () {
                                final slice = snapshot.categorySlices[i];
                                final matches = selectedTx.where((tx) {
                                  if (tx.type == 'income') return false;
                                  final name = categoryById[tx.categoryId]?.name ??
                                      'Uncategorized';
                                  return name == slice.name;
                                }).toList();
                                _showEntriesSheet(
                                  context,
                                  title: slice.name,
                                  entries: matches,
                                  categoryById: categoryById,
                                  symbol: symbol,
                                );
                              },
                              child: Padding(
                                padding: const EdgeInsets.symmetric(vertical: 4),
                                child: Row(
                                  children: [
                                    Container(
                                      width: 10,
                                      height: 10,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: colorForSlice(
                                          i,
                                          snapshot.categorySlices[i],
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        snapshot.categorySlices[i].name,
                                        style: const TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w700,
                                        ),
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    Column(
                                      crossAxisAlignment: CrossAxisAlignment.end,
                                      children: [
                                        Text(
                                          formatMoney(
                                            snapshot.categorySlices[i].amount,
                                            symbol,
                                          ),
                                          style: const TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                        Text(
                                          '${(snapshot.categorySlices[i].share * 100).round()}%',
                                          style: TextStyle(
                                            fontSize: 10.5,
                                            color: t.textMuted,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: t.pastelLilac,
            borderRadius: BorderRadius.circular(28),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Paid By',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: t.onHero,
                ),
              ),
              const SizedBox(height: 12),
              if (snapshot.paymentModeSplit.isEmpty)
                Text(
                  'No entries in this period yet.',
                  style: TextStyle(
                    fontSize: 13,
                    color: t.onHero.withValues(alpha: 0.78),
                  ),
                )
              else
                for (final entry in snapshot.paymentModeSplit.entries) ...[
                  GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () {
                      final matches = selectedTx
                          .where((tx) =>
                              tx.type != 'income' && tx.paymentMode == entry.key)
                          .toList();
                      _showEntriesSheet(
                        context,
                        title: 'Paid by ${entry.key}',
                        entries: matches,
                        categoryById: categoryById,
                        symbol: symbol,
                      );
                    },
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              entry.key,
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: t.onHero,
                              ),
                            ),
                            Text(
                              '${formatMoney(snapshot.paymentModeAmounts[entry.key] ?? 0, symbol)}  •  ${(entry.value * 100).round()}%',
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w900,
                                color: t.onHero,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(999),
                          child: LinearProgressIndicator(
                            value: entry.value,
                            minHeight: 8,
                            backgroundColor: t.onHero.withValues(alpha: 0.16),
                            valueColor:
                                AlwaysStoppedAnimation<Color>(t.inkStrong),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                ],
            ],
          ),
        ),
        const SizedBox(height: 14),

        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: t.pastelBlue,
            borderRadius: BorderRadius.circular(28),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Weekly Spend',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: t.onHero,
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                height: 140,
                child: BarChart(
                  BarChartData(
                    maxY: maxWeek * 1.25,
                    borderData: FlBorderData(show: false),
                    gridData: const FlGridData(show: false),
                    titlesData: FlTitlesData(
                      topTitles: const AxisTitles(
                          sideTitles: SideTitles(showTitles: false)),
                      rightTitles: const AxisTitles(
                          sideTitles: SideTitles(showTitles: false)),
                      leftTitles: const AxisTitles(
                          sideTitles: SideTitles(showTitles: false)),
                      bottomTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          reservedSize: 28,
                          getTitlesWidget: (v, _) => Padding(
                            padding: const EdgeInsets.only(top: 6),
                            child: Text(
                              'W${v.toInt() + 1}',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: t.onHero,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    barGroups: [
                      for (var i = 0; i < 4; i++)
                        BarChartGroupData(
                          x: i,
                          barRods: [
                            BarChartRodData(
                              toY: snapshot.weeklySpend[i],
                              width: 28,
                              color: t.inkStrong,
                              borderRadius: BorderRadius.circular(999),
                            ),
                          ],
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  for (var i = 0; i < 4; i++)
                    Expanded(
                      child: Text(
                        formatMoney(snapshot.weeklySpend[i], symbol),
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          color: t.onHero.withValues(alpha: 0.78),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _StatPillMetric extends StatelessWidget {
  const _StatPillMetric({
    required this.label,
    required this.value,
    this.valueColor,
  });

  final String label;
  final String value;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    final t = context.koinTheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFFF3F5FA),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w600,
              color: t.textMuted,
            ),
          ),
          const SizedBox(height: 2),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w800,
                color: valueColor ?? t.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
