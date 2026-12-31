import 'dart:math' as math;
import '../data/database/app_database.dart';

enum BudgetAlertLevel { normal, warning, overspent }

class BucketProgress {
  const BucketProgress({
    required this.category,
    required this.limit,
    required this.spent,
    required this.rolloverBonus,
  });

  final Category category;
  final double limit;
  final double spent;
  final double rolloverBonus;

  double get effectiveLimit => limit + rolloverBonus;
  double get remaining => effectiveLimit - spent;
  double get ratio =>
      effectiveLimit <= 0 ? (spent > 0 ? 1.0 : 0.0) : spent / effectiveLimit;
  double get clampedRatio => ratio.clamp(0.0, 1.0);

  BudgetAlertLevel get alertLevel {
    if (effectiveLimit <= 0 && spent > 0) return BudgetAlertLevel.overspent;
    if (ratio >= 1.0) return BudgetAlertLevel.overspent;
    if (ratio >= 0.8) return BudgetAlertLevel.warning;
    return BudgetAlertLevel.normal;
  }
}

class MonthlyBudgetSummary {
  const MonthlyBudgetSummary({
    required this.monthlyTarget,
    required this.totalAllocated,
    required this.totalSpent,
    required this.totalIncome,
    required this.daysLeftInMonth,
    required this.buckets,
  });

  final double monthlyTarget;
  final double totalAllocated;
  final double totalSpent;
  final double totalIncome;
  final int daysLeftInMonth;
  final List<BucketProgress> buckets;

  double get remainingTarget => monthlyTarget - totalSpent;
  double get unallocated => monthlyTarget - totalAllocated;
  double get safeToSpendPerDay =>
      daysLeftInMonth <= 0 ? 0 : math.max(0, remainingTarget) / daysLeftInMonth;
  double get spentRatio =>
      monthlyTarget <= 0 ? 0 : (totalSpent / monthlyTarget).clamp(0.0, 1.0);
}

/// Computes the numeric budget limit for one category given the monthly target.
double computeBucketLimit(Category category, double monthlyTarget) {
  if (category.allocationType == 'percent') {
    return monthlyTarget * (category.allocationValue / 100.0);
  }
  return category.allocationValue;
}

/// Computes positive unused budget carryover when rollover is enabled.
double computeRolloverBonus({
  required bool rolloverEnabled,
  required double previousLimit,
  required double previousSpent,
}) {
  if (!rolloverEnabled) return 0;
  return math.max(0, previousLimit - previousSpent);
}

/// Computes days remaining in [referenceDate]'s month (inclusive of today).
int computeDaysLeftInMonth(DateTime referenceDate) {
  final daysInMonth =
      DateTime(referenceDate.year, referenceDate.month + 1, 0).day;
  return math.max(1, daysInMonth - referenceDate.day + 1);
}

/// Sums recurring bills not yet marked paid for [monthKey] (format `YYYY-MM`).
double computeUnpaidBillsTotal(
  List<RecurringBill> bills,
  String monthKey,
) {
  double total = 0;
  for (final bill in bills) {
    if (bill.lastPaidMonth != monthKey) {
      total += bill.amount;
    }
  }
  return total;
}

/// Computes the daily safe limit after reserving unpaid fixed bills.
/// Paid bills are already recorded as expenses, so only unpaid bills are reserved.
double computeSpendableDailyLimit({
  required double target,
  required double unpaidBillsTotal,
  required int totalDays,
}) {
  if (totalDays <= 0) return 0;
  return math.max(0, target - unpaidBillsTotal) / totalDays;
}

class BudgetSplitSlice {
  const BudgetSplitSlice({
    required this.name,
    required this.iconKey,
    required this.colorHex,
    required this.percent,
    this.trackAchievement = false,
  });

  final String name;
  final String iconKey;
  final String colorHex;
  final double percent;
  final bool trackAchievement;
}

class BudgetSplitPreset {
  const BudgetSplitPreset({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.slices,
  });

  final String id;
  final String title;
  final String subtitle;
  final List<BudgetSplitSlice> slices;

  double get totalPercent => slices.fold(0, (s, slice) => s + slice.percent);
}

const List<BudgetSplitPreset> kBudgetSplitPresets = [
  BudgetSplitPreset(
    id: '50_30_20',
    title: '50 / 30 / 20  Balanced',
    subtitle: 'Simple everyday split for most people',
    slices: [
      BudgetSplitSlice(
        name: 'Needs & Bills',
        iconKey: 'home',
        colorHex: '#0284C7',
        percent: 50,
      ),
      BudgetSplitSlice(
        name: 'Daily & Fun',
        iconKey: 'food',
        colorHex: '#F59E0B',
        percent: 30,
      ),
      BudgetSplitSlice(
        name: 'Savings',
        iconKey: 'savings',
        colorHex: '#059669',
        percent: 20,
        trackAchievement: true,
      ),
    ],
  ),
  BudgetSplitPreset(
    id: '60_20_20',
    title: '60 / 20 / 20  Essentials First',
    subtitle: 'When rent, groceries & bills take more',
    slices: [
      BudgetSplitSlice(
        name: 'Essentials',
        iconKey: 'groceries',
        colorHex: '#0284C7',
        percent: 60,
      ),
      BudgetSplitSlice(
        name: 'Daily Life',
        iconKey: 'coffee',
        colorHex: '#8B5CF6',
        percent: 20,
      ),
      BudgetSplitSlice(
        name: 'Savings',
        iconKey: 'savings',
        colorHex: '#059669',
        percent: 20,
        trackAchievement: true,
      ),
    ],
  ),
  BudgetSplitPreset(
    id: '40_40_20',
    title: '40 / 40 / 20  Daily & Travel',
    subtitle: 'Great for commuters, students & flexible weeks',
    slices: [
      BudgetSplitSlice(
        name: 'Fixed & Needs',
        iconKey: 'phone',
        colorHex: '#0284C7',
        percent: 40,
      ),
      BudgetSplitSlice(
        name: 'Food & Travel',
        iconKey: 'travel',
        colorHex: '#EC4899',
        percent: 40,
      ),
      BudgetSplitSlice(
        name: 'Savings',
        iconKey: 'savings',
        colorHex: '#059669',
        percent: 20,
        trackAchievement: true,
      ),
    ],
  ),
];

/// Builds the full monthly summary from target, active categories, and month transactions.
MonthlyBudgetSummary calculateMonthlySummary({
  required double monthlyTarget,
  required List<Category> categories,
  required List<Transaction> monthTransactions,
  DateTime? referenceDate,
  Map<int, double> rolloverBonuses = const {},
}) {
  final spentByCategory = <int, double>{};
  double totalSpent = 0;
  double totalIncome = 0;

  for (final tx in monthTransactions) {
    if (tx.type == 'income') {
      totalIncome += tx.amount;
    } else {
      totalSpent += tx.amount;
      final catId = tx.categoryId;
      if (catId != null) {
        spentByCategory[catId] = (spentByCategory[catId] ?? 0) + tx.amount;
      }
    }
  }

  double totalAllocated = 0;
  final buckets = <BucketProgress>[];
  for (final c in categories) {
    final limit = computeBucketLimit(c, monthlyTarget);
    totalAllocated += limit;
    buckets.add(
      BucketProgress(
        category: c,
        limit: limit,
        spent: spentByCategory[c.id] ?? 0,
        rolloverBonus: rolloverBonuses[c.id] ?? 0,
      ),
    );
  }

  return MonthlyBudgetSummary(
    monthlyTarget: monthlyTarget,
    totalAllocated: totalAllocated,
    totalSpent: totalSpent,
    totalIncome: totalIncome,
    daysLeftInMonth: computeDaysLeftInMonth(referenceDate ?? DateTime.now()),
    buckets: buckets,
  );
}
