import 'package:flutter_test/flutter_test.dart';
import 'package:openkoin/data/database/app_database.dart';
import 'package:openkoin/domain/daily_habits.dart';

Transaction _tx({
  required int id,
  required double amount,
  required DateTime date,
  String note = '',
  String mode = 'UPI',
  String type = 'expense',
  int? categoryId,
}) =>
    Transaction(
      id: id,
      type: type,
      amount: amount,
      currencyCode: 'INR',
      categoryId: categoryId,
      paymentMode: mode,
      date: date,
      note: note,
      createdAt: date,
    );

void main() {
  test('computeFrequentTemplates groups repeats and ignores income/single-use',
      () {
    final txs = [
      _tx(id: 1, amount: 20, date: DateTime(2026, 12, 28), note: 'Chai', mode: 'Cash'),
      _tx(id: 2, amount: 20, date: DateTime(2026, 12, 29), note: 'chai', mode: 'Cash'),
      _tx(id: 3, amount: 20, date: DateTime(2026, 12, 30), note: 'Chai', mode: 'Cash'),
      _tx(id: 4, amount: 40, date: DateTime(2026, 12, 29), note: 'Metro', mode: 'UPI'),
      _tx(id: 5, amount: 40, date: DateTime(2026, 12, 30), note: 'Metro', mode: 'UPI'),
      // Single use -> excluded by default
      _tx(id: 6, amount: 500, date: DateTime(2026, 12, 30), note: 'Shoes', mode: 'Card'),
      // Income -> ignored
      _tx(id: 7, amount: 5000, date: DateTime(2026, 12, 28), note: 'Salary', type: 'income'),
      _tx(id: 8, amount: 5000, date: DateTime(2026, 12, 29), note: 'Salary', type: 'income'),
    ];

    final templates = computeFrequentTemplates(txs);
    expect(templates.length, 2);
    expect(templates[0].label, 'Chai');
    expect(templates[0].count, 3);
    expect(templates[0].amount, 20);
    expect(templates[0].paymentMode, 'Cash');
    expect(templates[1].label, 'Metro');
    expect(templates[1].count, 2);
  });

  test('computeUnderBudgetStreak counts consecutive days since first expense', () {
    final now = DateTime(2026, 12, 30);
    final txs = [
      // Day 26: over limit (breaks streak)
      _tx(id: 1, amount: 1500, date: DateTime(2026, 12, 26)),
      // Day 27: under limit
      _tx(id: 2, amount: 400, date: DateTime(2026, 12, 27)),
      // Day 28: zero spend (counts toward streak)
      // Day 29: under limit
      _tx(id: 3, amount: 600, date: DateTime(2026, 12, 29)),
      // Day 30: exactly at limit (counts)
      _tx(id: 4, amount: 1000, date: DateTime(2026, 12, 30)),
    ];

    expect(
      computeUnderBudgetStreak(transactions: txs, dailyLimit: 1000, now: now),
      4,
    );
  });

  test('computeUnderBudgetStreak returns 0 on empty history or zero limit', () {
    expect(
      computeUnderBudgetStreak(
        transactions: const [],
        dailyLimit: 1000,
        now: DateTime(2026, 12, 30),
      ),
      0,
    );
    expect(
      computeUnderBudgetStreak(
        transactions: [_tx(id: 1, amount: 100, date: DateTime(2026, 12, 30))],
        dailyLimit: 0,
        now: DateTime(2026, 12, 30),
      ),
      0,
    );
  });
}
