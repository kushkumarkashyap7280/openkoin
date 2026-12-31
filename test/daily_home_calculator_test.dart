import 'package:flutter_test/flutter_test.dart';
import 'package:openkoin/data/database/app_database.dart';
import 'package:openkoin/domain/daily_home_calculator.dart';

Transaction _tx({
  required int id,
  required double amount,
  required String type,
  required DateTime date,
}) =>
    Transaction(
      id: id,
      type: type,
      amount: amount,
      currencyCode: 'INR',
      paymentMode: 'UPI',
      date: date,
      note: '',
      createdAt: date,
    );

void main() {
  test('computes daily left, income, ratio, unpaid bills, and weekly map', () {
    // Wednesday 2026-12-30 (weekday 3) -> Monday is 2026-12-28 (index 0)
    final now = DateTime(2026, 12, 30, 14);
    final bills = [
      const RecurringBill(
        id: 1,
        title: 'Rent',
        amount: 3000,
        dueDay: 5,
        paymentMode: 'UPI',
        isActive: true,
        lastPaidMonth: '',
      ),
      const RecurringBill(
        id: 2,
        title: 'Internet',
        amount: 500,
        dueDay: 10,
        paymentMode: 'UPI',
        isActive: true,
        lastPaidMonth: '2026-12',
      ),
    ];

    final snapshot = computeDailyHomeSnapshot(
      target: 33000,
      totalDays: 30,
      remainingTarget: 32400,
      bills: bills,
      periodTransactions: [
        _tx(id: 1, amount: 400, type: 'expense', date: DateTime(2026, 12, 30)),
        _tx(id: 2, amount: 1200, type: 'income', date: DateTime(2026, 12, 30)),
        _tx(id: 3, amount: 200, type: 'expense', date: DateTime(2026, 12, 28)),
        // Outside current Monday-Sunday week
        _tx(id: 4, amount: 900, type: 'expense', date: DateTime(2026, 12, 20)),
      ],
      now: now,
    );

    // (33000 - 3000 unpaid rent) / 30 = 1000/day
    expect(snapshot.unpaidBillsTotal, 3000);
    expect(snapshot.dailyLimit, 1000);
    expect(snapshot.todaySpent, 400);
    expect(snapshot.todayIncome, 1200);
    expect(snapshot.dailyLeft, 600);
    expect(snapshot.todayRatio, 0.4);
    expect(snapshot.spendableLeft, 29400);
    expect(snapshot.dailySpendByWeekday[0], 200);
    expect(snapshot.dailySpendByWeekday[2], 400);
    expect(snapshot.dailySpendByWeekday.length, 2);
  });

  test('clamps todayRatio to 0 when dailyLimit is zero or negative', () {
    final snapshot = computeDailyHomeSnapshot(
      target: 1000,
      totalDays: 10,
      remainingTarget: 0,
      bills: const [
        RecurringBill(
          id: 1,
          title: 'Rent',
          amount: 2000,
          dueDay: 1,
          paymentMode: 'UPI',
          isActive: true,
          lastPaidMonth: '',
        ),
      ],
      periodTransactions: [
        _tx(id: 1, amount: 150, type: 'expense', date: DateTime(2026, 12, 30)),
      ],
      now: DateTime(2026, 12, 30),
    );

    expect(snapshot.dailyLimit, 0);
    expect(snapshot.todayRatio, 0);
  });

  test('returns hasTarget false and neutral dailyLeft when target is skipped', () {
    final snapshot = computeDailyHomeSnapshot(
      target: 0,
      totalDays: 1,
      remainingTarget: 0,
      bills: const [],
      periodTransactions: [
        _tx(id: 1, amount: 250, type: 'expense', date: DateTime(2026, 12, 31)),
      ],
      now: DateTime(2026, 12, 31),
    );

    expect(snapshot.hasTarget, isFalse);
    expect(snapshot.dailyLimit, 0);
    expect(snapshot.dailyLeft, 0);
    expect(snapshot.todaySpent, 250);
    expect(snapshot.todayRatio, 0);
  });
}
