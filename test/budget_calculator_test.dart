import 'package:flutter_test/flutter_test.dart';
import 'package:openkoin/data/database/app_database.dart';
import 'package:openkoin/domain/budget_calculator.dart';

void main() {
  Category makeCategory({
    int id = 1,
    String name = 'Food',
    String type = 'fixed',
    double value = 5000,
    bool rollover = false,
  }) =>
      Category(
        id: id,
        name: name,
        iconKey: 'food',
        colorHex: '#38BDF8',
        allocationType: type,
        allocationValue: value,
        rollover: rollover,
        isArchived: false,
        sortOrder: 0,
      );

  Transaction makeTx({
    required double amount,
    String type = 'expense',
    int? categoryId = 1,
  }) =>
      Transaction(
        id: 1,
        type: type,
        amount: amount,
        currencyCode: 'INR',
        categoryId: categoryId,
        paymentMode: 'UPI',
        date: DateTime(2026, 12, 10),
        note: '',
        createdAt: DateTime(2026, 12, 10),
      );

  test('computes fixed and percentage bucket limits accurately', () {
    final fixed = makeCategory(type: 'fixed', value: 4000);
    final pct = makeCategory(id: 2, type: 'percent', value: 20);
    expect(computeBucketLimit(fixed, 25000), 4000);
    expect(computeBucketLimit(pct, 25000), 5000);
  });

  test('calculates rollover bonus only when enabled and positive', () {
    expect(
      computeRolloverBonus(
        rolloverEnabled: true,
        previousLimit: 4000,
        previousSpent: 2800,
      ),
      1200,
    );
    expect(
      computeRolloverBonus(
        rolloverEnabled: true,
        previousLimit: 4000,
        previousSpent: 5200,
      ),
      0,
    );
    expect(
      computeRolloverBonus(
        rolloverEnabled: false,
        previousLimit: 4000,
        previousSpent: 1000,
      ),
      0,
    );
  });

  test('triggers warning at 80% and overspent at 100%', () {
    final cats = [
      makeCategory(id: 1, name: 'Food', value: 1000),
      makeCategory(id: 2, name: 'Travel', value: 1000),
      makeCategory(id: 3, name: 'Bills', value: 1000),
    ];
    final txs = [
      makeTx(amount: 500, categoryId: 1),
      makeTx(amount: 850, categoryId: 2),
      makeTx(amount: 1200, categoryId: 3),
    ];

    final summary = calculateMonthlySummary(
      monthlyTarget: 5000,
      categories: cats,
      monthTransactions: txs,
      referenceDate: DateTime(2026, 12, 22), // 10 days left inclusive
    );

    expect(summary.totalSpent, 2550);
    expect(summary.totalAllocated, 3000);
    expect(summary.unallocated, 2000);
    expect(summary.daysLeftInMonth, 10);
    expect(summary.safeToSpendPerDay, 245);
    expect(summary.buckets[0].alertLevel, BudgetAlertLevel.normal);
    expect(summary.buckets[1].alertLevel, BudgetAlertLevel.warning);
    expect(summary.buckets[2].alertLevel, BudgetAlertLevel.overspent);
  });

  test('subtracts only unpaid recurring bills from spendable daily limit', () {
    final bills = [
      RecurringBill(
        id: 1,
        title: 'Rent',
        amount: 6000,
        dueDay: 1,
        paymentMode: 'Bank',
        lastPaidMonth: '',
        categoryId: null,
        isActive: true,
      ),
      RecurringBill(
        id: 2,
        title: 'Wi-Fi',
        amount: 1000,
        dueDay: 5,
        paymentMode: 'UPI',
        lastPaidMonth: '2026-12',
        categoryId: null,
        isActive: true,
      ),
    ];

    final unpaid = computeUnpaidBillsTotal(bills, '2026-12');
    expect(unpaid, 6000);
    expect(
      computeSpendableDailyLimit(
        target: 30000,
        unpaidBillsTotal: unpaid,
        totalDays: 30,
      ),
      800,
    );
    expect(
      computeSpendableDailyLimit(
        target: 5000,
        unpaidBillsTotal: 6000,
        totalDays: 30,
      ),
      0,
    );
  });

  test('every quick split preset totals exactly 100%', () {
    for (final preset in kBudgetSplitPresets) {
      expect(preset.totalPercent, 100, reason: preset.id);
      expect(preset.slices.isNotEmpty, true);
    }
  });
}
