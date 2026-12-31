import '../data/database/app_database.dart';
import 'budget_calculator.dart';

/// Pure snapshot of today's spending status and weekly spend buckets for Home.
class DailyHomeSnapshot {
  const DailyHomeSnapshot({
    required this.dailyLimit,
    required this.todaySpent,
    required this.todayIncome,
    required this.dailyLeft,
    required this.todayRatio,
    required this.spendableLeft,
    required this.unpaidBillsTotal,
    required this.dailySpendByWeekday,
  });

  final double dailyLimit;
  final double todaySpent;
  final double todayIncome;
  final double dailyLeft;
  final double todayRatio;
  final double spendableLeft;
  final double unpaidBillsTotal;
  final Map<int, double> dailySpendByWeekday;
}

/// Computes Home screen's daily budget status and Monday–Sunday spend map.
DailyHomeSnapshot computeDailyHomeSnapshot({
  required double target,
  required int totalDays,
  required double remainingTarget,
  required List<RecurringBill> bills,
  required List<Transaction> periodTransactions,
  required DateTime now,
}) {
  final today = DateTime(now.year, now.month, now.day);
  final monthKey = '${now.year}-${now.month.toString().padLeft(2, '0')}';
  final unpaidBillsTotal = computeUnpaidBillsTotal(bills, monthKey);
  final dailyLimit = computeSpendableDailyLimit(
    target: target,
    unpaidBillsTotal: unpaidBillsTotal,
    totalDays: totalDays,
  );
  final spendableLeft = remainingTarget - unpaidBillsTotal;

  double todaySpent = 0;
  double todayIncome = 0;
  final monday = today.subtract(Duration(days: today.weekday - 1));
  final dailySpend = <int, double>{};

  for (final tx in periodTransactions) {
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

  return DailyHomeSnapshot(
    dailyLimit: dailyLimit,
    todaySpent: todaySpent,
    todayIncome: todayIncome,
    dailyLeft: dailyLeft,
    todayRatio: todayRatio,
    spendableLeft: spendableLeft,
    unpaidBillsTotal: unpaidBillsTotal,
    dailySpendByWeekday: dailySpend,
  );
}
