import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/currency/currency_presets.dart';
import '../../core/theme/openkoin_theme.dart';
import '../../data/providers/database_providers.dart';
import '../../domain/budget_calculator.dart';
import '../../domain/ledger_calculator.dart';
import '../../shared/widgets/glass_widgets.dart';
import '../transactions/quick_add_sheet.dart';
import '../transactions/transaction_detail_screen.dart';
import 'home_daily_hero_card.dart';
import 'home_weekly_strip.dart';
import 'home_widgets.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  String _searchQuery = '';
  String _filter = 'All';

  @override
  Widget build(BuildContext context) {
    final t = context.koinTheme;
    final settings = ref.watch(settingsStreamProvider).valueOrNull;
    final symbol = settings?.currencySymbol ?? '₹';
    final target = settings?.monthlyTarget ?? 25000;
    final categories =
        ref.watch(activeCategoriesProvider).valueOrNull ?? const [];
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
    final today = DateTime(now.year, now.month, now.day);
    final monthKey = '${now.year}-${now.month.toString().padLeft(2, '0')}';
    final unpaidBillsTotal = computeUnpaidBillsTotal(bills, monthKey);
    final daysLeft = range.daysLeft(now);
    final dailyLimit = computeSpendableDailyLimit(
      target: target,
      unpaidBillsTotal: unpaidBillsTotal,
      totalDays: range.totalDays,
    );
    final spendableLeft = summary.remainingTarget - unpaidBillsTotal;

    double todaySpent = 0;
    double todayIncome = 0;
    final monday = today.subtract(Duration(days: today.weekday - 1));
    final dailySpend = <int, double>{};
    for (final tx in periodTx) {
      final d = DateTime(tx.date.year, tx.date.month, tx.date.day);
      if (tx.type == 'income') {
        if (d == today) todayIncome += tx.amount;
        continue;
      }
      if (d == today) todaySpent += tx.amount;
      final diff = d.difference(monday).inDays;
      if (diff >= 0 && diff < 7) {
        dailySpend[diff] = (dailySpend[diff] ?? 0) + tx.amount;
      }
    }
    final dailyLeft = dailyLimit - todaySpent;
    final todayRatio =
        dailyLimit <= 0 ? 0.0 : (todaySpent / dailyLimit).clamp(0.0, 1.0);

    final categoryById = {for (final c in categories) c.id: c};
    final q = _searchQuery.trim().toLowerCase();
    final visibleTx = periodTx.where((tx) {
      if (_filter == 'Spent' && tx.type == 'income') return false;
      if (_filter == 'Got' && tx.type != 'income') return false;
      if (kPaymentModes.contains(_filter) && tx.paymentMode != _filter) {
        return false;
      }
      if (q.isEmpty) return true;
      final catName = categoryById[tx.categoryId]?.name.toLowerCase() ?? '';
      return tx.note.toLowerCase().contains(q) ||
          catName.contains(q) ||
          tx.paymentMode.toLowerCase().contains(q);
    }).toList();

    final filterOptions = ['All', 'Spent', 'Got', ...kPaymentModes];

    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 4, 18, 130),
      children: [
        HomeDailyHeroCard(
          dailyLeft: dailyLeft,
          todayIncome: todayIncome,
          todaySpent: todaySpent,
          todayRatio: todayRatio,
          spendableLeft: spendableLeft,
          periodLabel: periodConfig.mode.label,
          daysLeft: daysLeft,
          symbol: symbol,
          onAddIncome: () => showQuickAddSheet(context, initialType: 'income'),
          onAddExpense: () =>
              showQuickAddSheet(context, initialType: 'expense'),
        ),
        const SizedBox(height: 14),
        HomeWeeklyStrip(
          todayWeekday: today.weekday,
          dailySpend: dailySpend,
          dailyLimit: dailyLimit,
          symbol: symbol,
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
        const SizedBox(height: 10),
        Container(
          margin: const EdgeInsets.only(bottom: 10),
          decoration: BoxDecoration(
            color: const Color(0xFFF0F1F5),
            borderRadius: BorderRadius.circular(999),
          ),
          child: TextField(
            onChanged: (v) => setState(() => _searchQuery = v),
            decoration: InputDecoration(
              hintText: 'Search notes, Cash, UPI...',
              hintStyle: TextStyle(color: t.textMuted, fontSize: 13.5),
              prefixIcon:
                  Icon(Icons.search_rounded, size: 19, color: t.textMuted),
              border: InputBorder.none,
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            ),
          ),
        ),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: filterOptions.map((mode) {
              final selected = _filter == mode;
              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: GestureDetector(
                  onTap: () => setState(() => _filter = mode),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 160),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 9,
                    ),
                    decoration: BoxDecoration(
                      color: selected ? t.inkStrong : Colors.white,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                        color: selected ? Colors.transparent : t.glassBorder,
                      ),
                    ),
                    child: Text(
                      mode,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: selected ? t.onInk : t.textPrimary,
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: 12),
        if (visibleTx.isEmpty)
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
                    color: periodTx.isEmpty ? t.pastelMint : t.pastelBlue,
                  ),
                  child: Icon(
                    periodTx.isEmpty
                        ? Icons.add_rounded
                        : Icons.filter_alt_off_rounded,
                    size: 25,
                    color: t.onHero,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  periodTx.isEmpty ? 'No entries yet' : 'No matching entries',
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  periodTx.isEmpty
                      ? 'Tap Got Money or Spent above to add your first entry.'
                      : 'Try clearing your search or choosing All.',
                  style: TextStyle(fontSize: 13, color: t.textMuted),
                  textAlign: TextAlign.center,
                ),
                if (periodTx.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      shape: const StadiumBorder(),
                      foregroundColor: t.textPrimary,
                    ),
                    onPressed: () => setState(() {
                      _searchQuery = '';
                      _filter = 'All';
                    }),
                    child: const Text('Clear Filters'),
                  ),
                ],
              ],
            ),
          )
        else
          for (final tx in visibleTx.take(5)) ...[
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
            ),
            const SizedBox(height: 10),
          ],
      ],
    );
  }
}
