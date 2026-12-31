import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/currency/currency_presets.dart';
import '../../core/theme/openkoin_theme.dart';
import '../../data/database/app_database.dart';
import '../../data/database/database_queries.dart';
import '../../data/providers/database_providers.dart';
import '../../domain/budget_calculator.dart';
import '../../domain/daily_habits.dart';
import '../../domain/daily_home_calculator.dart';
import '../../domain/ledger_calculator.dart';
import '../../shared/widgets/glass_widgets.dart';
import '../transactions/quick_add_sheet.dart';
import '../transactions/transaction_detail_screen.dart';
import 'home_daily_hero_card.dart';
import 'home_weekly_strip.dart';
import 'home_widgets.dart';

/// Focused daily Home screen: today's balance, 1-tap frequent repeats,
/// weekly strip with under-budget streak, people summary, and latest 5 entries.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  Future<void> _logAndOfferUndo(
    BuildContext context,
    WidgetRef ref, {
    required String label,
    required String type,
    required double amount,
    required String currencyCode,
    required String symbol,
    required String paymentMode,
    required String note,
    int? categoryId,
  }) async {
    HapticFeedback.lightImpact();
    final db = ref.read(appDatabaseProvider);
    final newId = await db.addTransaction(
      type: type,
      amount: amount,
      currencyCode: currencyCode,
      categoryId: categoryId,
      paymentMode: paymentMode,
      date: DateTime.now(),
      note: note,
    );
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('Added $label (${formatMoney(amount, symbol)})'),
          action: SnackBarAction(
            label: 'Undo',
            onPressed: () => db.deleteTransaction(newId),
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.koinTheme;
    final settings = ref.watch(settingsStreamProvider).valueOrNull;
    final symbol = settings?.currencySymbol ?? '₹';
    final currencyCode = settings?.currencyCode ?? 'INR';
    final target = settings?.monthlyTarget ?? 25000;
    final categories =
        ref.watch(activeCategoriesProvider).valueOrNull ?? const [];
    final allTx = ref.watch(allTransactionsProvider).valueOrNull ?? const [];
    final periodTx = ref.watch(periodTransactionsProvider);
    final range = ref.watch(activeBudgetRangeProvider);
    final periodConfig = ref.watch(budgetPeriodProvider);
    final people = ref.watch(peopleProvider).valueOrNull ?? const [];
    final ledgerEntries =
        ref.watch(allLedgerEntriesProvider).valueOrNull ?? const [];
    final bills = ref.watch(recurringBillsProvider).valueOrNull ?? const [];
    final attachments =
        ref.watch(attachmentsProvider).valueOrNull ?? const [];

    final attachmentCounts = <int, int>{};
    for (final a in attachments) {
      if (a.ownerType == 'transaction') {
        attachmentCounts[a.ownerId] = (attachmentCounts[a.ownerId] ?? 0) + 1;
      }
    }

    final summary = calculateMonthlySummary(
      monthlyTarget: target,
      categories: categories,
      monthTransactions: periodTx,
    );
    final ledgerSummary = calculateLedgerSummary(
      people: people,
      entries: ledgerEntries,
    );

    final now = DateTime.now();
    final daysLeft = range.daysLeft(now);
    final daily = computeDailyHomeSnapshot(
      target: target,
      totalDays: range.totalDays,
      remainingTarget: summary.remainingTarget,
      bills: bills,
      periodTransactions: periodTx,
      now: now,
    );

    final categoryById = {for (final c in categories) c.id: c};
    final frequent = computeFrequentTemplates(
      allTx,
      categoriesById: categoryById,
      limit: 5,
    );
    final streakDays = computeUnderBudgetStreak(
      transactions: allTx,
      dailyLimit: daily.dailyLimit,
      now: now,
    );

    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 4, 18, 130),
      children: [
        HomeDailyHeroCard(
          hasTarget: daily.hasTarget,
          dailyLeft: daily.dailyLeft,
          todayIncome: daily.todayIncome,
          todaySpent: daily.todaySpent,
          todayRatio: daily.todayRatio,
          spendableLeft: daily.spendableLeft,
          periodLabel: periodConfig.mode.label,
          daysLeft: daysLeft,
          symbol: symbol,
          onTapDetails: daily.hasTarget
              ? () => _showDailyLimitBreakdown(
                    context,
                    target: target,
                    unpaidBillsTotal: daily.unpaidBillsTotal,
                    totalDays: range.totalDays,
                    daysLeft: daysLeft,
                    dailyLimit: daily.dailyLimit,
                    todaySpent: daily.todaySpent,
                    todayIncome: daily.todayIncome,
                    dailyLeft: daily.dailyLeft,
                    periodLabel: periodConfig.mode.label,
                    symbol: symbol,
                  )
              : () => context.go('/settings'),
          onAddIncome: () {
            HapticFeedback.lightImpact();
            showQuickAddSheet(context, initialType: 'income');
          },
          onAddExpense: () {
            HapticFeedback.lightImpact();
            showQuickAddSheet(context, initialType: 'expense');
          },
        ),
        if (frequent.isNotEmpty) ...[
          const SizedBox(height: 12),
          _QuickRepeatStrip(
            templates: frequent,
            symbol: symbol,
            onTap: (tpl) => _logAndOfferUndo(
              context,
              ref,
              label: tpl.label,
              type: 'expense',
              amount: tpl.amount,
              currencyCode: currencyCode,
              symbol: symbol,
              paymentMode: tpl.paymentMode,
              note: tpl.note,
              categoryId: tpl.categoryId,
            ),
          ),
        ],
        const SizedBox(height: 14),
        HomeWeeklyStrip(
          todayWeekday: now.weekday,
          dailySpend: daily.dailySpendByWeekday,
          dailyLimit: daily.dailyLimit,
          symbol: symbol,
          streakDays: streakDays,
          trackingStartDate: settings?.trackingStartDate,
          referenceDate: now,
          onTapDay: (weekdayIndex) => _showDayDetailsSheet(
            context,
            now: now,
            weekdayIndex: weekdayIndex,
            allTx: allTx,
            categoryById: categoryById,
            attachmentCounts: attachmentCounts,
            dailyLimit: daily.dailyLimit,
            symbol: symbol,
          ),
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: HomePastelStatCard(
                key: const Key('home_people_receive_card'),
                background: t.pastelLilac,
                ink: t.onHero,
                badgeBg: t.inkStrong,
                badgeFg: t.onInk,
                icon: Icons.south_west_rounded,
                title: "Money You'll Get",
                value: formatMoney(ledgerSummary.totalToReceive, symbol),
                caption: 'Tap to open People',
                onTap: () => context.go('/people'),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: HomePastelStatCard(
                key: const Key('home_people_owe_card'),
                background: t.pastelOrange,
                ink: t.onHero,
                badgeBg: t.inkStrong,
                badgeFg: t.onInk,
                icon: Icons.north_east_rounded,
                title: 'Money You Owe',
                value: formatMoney(ledgerSummary.totalToPay, symbol),
                caption: 'Tap to open People',
                onTap: () => context.go('/people'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 22),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Recent Entries',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
            GestureDetector(
              onTap: () => context.go('/transactions'),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: t.inkStrong,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  'See All',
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
        const SizedBox(height: 12),
        if (periodTx.isEmpty)
          GlassCard(
            borderRadius: 28,
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                Container(
                  width: 50,
                  height: 50,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: t.pastelMint,
                  ),
                  child: Icon(
                    Icons.add_rounded,
                    size: 25,
                    color: t.onHero,
                  ),
                ),
                const SizedBox(height: 10),
                const Text(
                  'No entries yet',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Tap Got Money or Spent above to add your first entry.',
                  style: TextStyle(fontSize: 13, color: t.textMuted),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          )
        else
          for (final tx in periodTx.take(5)) ...[
            HomeTransactionTile(
              tx: tx,
              category: categoryById[tx.categoryId],
              symbol: symbol,
              attachmentCount: attachmentCounts[tx.id] ?? 0,
              onTap: () => Navigator.of(context, rootNavigator: true).push(
                MaterialPageRoute<void>(
                  builder: (_) => TransactionDetailScreen(transaction: tx),
                ),
              ),
              onRepeat: () => _repeatTransaction(
                context,
                ref,
                tx: tx,
                category: categoryById[tx.categoryId],
                currencyCode: currencyCode,
                symbol: symbol,
              ),
            ),
            const SizedBox(height: 10),
          ],
      ],
    );
  }

  Future<void> _showDailyLimitBreakdown(
    BuildContext context, {
    required double target,
    required double unpaidBillsTotal,
    required int totalDays,
    required int daysLeft,
    required double dailyLimit,
    required double todaySpent,
    required double todayIncome,
    required double dailyLeft,
    required String periodLabel,
    required String symbol,
  }) {
    final t = context.koinTheme;
    final spendableBudget = (target - unpaidBillsTotal).clamp(0, double.infinity);
    return showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      backgroundColor: const Color(0xFFFAFBFD),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '$periodLabel Limit Breakdown',
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 14),
              _BreakdownRow('$periodLabel target', formatMoney(target, symbol)),
              _BreakdownRow(
                'Unpaid bills set aside',
                '-${formatMoney(unpaidBillsTotal, symbol)}',
              ),
              const Divider(height: 20),
              _BreakdownRow(
                'Spendable ($totalDays days)',
                formatMoney(spendableBudget.toDouble(), symbol),
                bold: true,
              ),
              _BreakdownRow(
                'Daily limit',
                formatMoney(dailyLimit, symbol),
                bold: true,
              ),
              const SizedBox(height: 10),
              _BreakdownRow('Spent today', formatMoney(todaySpent, symbol)),
              _BreakdownRow('Got today', formatMoney(todayIncome, symbol)),
              _BreakdownRow(
                dailyLeft >= 0 ? 'Left today ($daysLeft d left)' : 'Over today',
                formatMoney(dailyLeft.abs(), symbol),
                bold: true,
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: t.inkStrong,
                    foregroundColor: t.onInk,
                    shape: const StadiumBorder(),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  onPressed: () {
                    Navigator.of(ctx).pop();
                    context.go('/plan');
                  },
                  child: const Text('Adjust Budgets & Bills'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _showDayDetailsSheet(
    BuildContext context, {
    required DateTime now,
    required int weekdayIndex,
    required List<Transaction> allTx,
    required Map<int, Category> categoryById,
    required Map<int, int> attachmentCounts,
    required double dailyLimit,
    required String symbol,
  }) {
    final t = context.koinTheme;
    final monday = DateTime(now.year, now.month, now.day)
        .subtract(Duration(days: now.weekday - 1));
    final dayDate = monday.add(Duration(days: weekdayIndex));
    const names = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    final dayLabel = '${names[weekdayIndex]}, ${dayDate.day}/${dayDate.month}';
    final dayEntries = allTx.where((tx) {
      final d = DateTime(tx.date.year, tx.date.month, tx.date.day);
      return d == dayDate;
    }).toList();
    double daySpent = 0;
    for (final tx in dayEntries) {
      if (tx.type != 'income') daySpent += tx.amount;
    }
    final pct =
        dailyLimit <= 0 ? 0 : ((daySpent / dailyLimit) * 100).round();

    return showModalBottomSheet<void>(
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
                    Text(
                      dayLabel,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      dayEntries.isEmpty
                          ? 'No entries'
                          : '${formatMoney(daySpent, symbol)} • $pct%',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: t.textMuted,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                if (dayEntries.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    child: Text(
                      'Nothing logged on this day.',
                      style: TextStyle(fontSize: 13.5, color: t.textMuted),
                    ),
                  )
                else
                  Flexible(
                    child: ListView.separated(
                      shrinkWrap: true,
                      itemCount: dayEntries.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 8),
                      itemBuilder: (_, i) {
                        final tx = dayEntries[i];
                        return HomeTransactionTile(
                          tx: tx,
                          category: categoryById[tx.categoryId],
                          symbol: symbol,
                          attachmentCount: attachmentCounts[tx.id] ?? 0,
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
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          shape: const StadiumBorder(),
                          foregroundColor: t.textPrimary,
                        ),
                        onPressed: () {
                          Navigator.of(ctx).pop();
                          context.go('/transactions');
                        },
                        child: const Text('All Transactions'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: FilledButton(
                        style: FilledButton.styleFrom(
                          backgroundColor: t.inkStrong,
                          foregroundColor: t.onInk,
                          shape: const StadiumBorder(),
                        ),
                        onPressed: () {
                          Navigator.of(ctx).pop();
                          showQuickAddSheet(context, initialType: 'expense');
                        },
                        child: const Text('Add Entry'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _repeatTransaction(
    BuildContext context,
    WidgetRef ref, {
    required Transaction tx,
    required Category? category,
    required String currencyCode,
    required String symbol,
  }) {
    final label = tx.note.isNotEmpty
        ? tx.note
        : (category?.name ?? (tx.type == 'income' ? 'Money Received' : 'Expense'));
    return _logAndOfferUndo(
      context,
      ref,
      label: label,
      type: tx.type,
      amount: tx.amount,
      currencyCode: currencyCode,
      symbol: symbol,
      paymentMode: tx.paymentMode,
      note: tx.note,
      categoryId: tx.categoryId,
    );
  }
}

class _BreakdownRow extends StatelessWidget {
  const _BreakdownRow(this.label, this.value, {this.bold = false});

  final String label;
  final String value;
  final bool bold;

  @override
  Widget build(BuildContext context) {
    final t = context.koinTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: bold ? FontWeight.w800 : FontWeight.w500,
              color: bold ? t.textPrimary : t.textMuted,
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: 14,
              fontWeight: bold ? FontWeight.w800 : FontWeight.w600,
              color: t.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}

class _QuickRepeatStrip extends StatelessWidget {
  const _QuickRepeatStrip({
    required this.templates,
    required this.symbol,
    required this.onTap,
  });

  final List<FrequentExpenseTemplate> templates;
  final String symbol;
  final ValueChanged<FrequentExpenseTemplate> onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.koinTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 6),
          child: Text(
            'Quick Repeat (1 tap)',
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: t.textMuted,
            ),
          ),
        ),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: templates.map((tpl) {
              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ActionChip(
                  backgroundColor: Colors.white,
                  side: BorderSide(color: t.glassBorder),
                  shape: const StadiumBorder(),
                  avatar: Icon(
                    Icons.bolt_rounded,
                    size: 16,
                    color: t.inkStrong,
                  ),
                  label: Text(
                    '${tpl.label} • ${formatMoney(tpl.amount, symbol)}',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: t.inkStrong,
                    ),
                  ),
                  onPressed: () => onTap(tpl),
                ),
              );
            }).toList(),
          ),
        ),
      ],
    );
  }
}
