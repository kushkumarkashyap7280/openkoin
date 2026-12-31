import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openkoin/core/currency/currency_presets.dart';
import 'package:openkoin/data/database/app_database.dart';
import 'package:openkoin/data/database/database_queries.dart';

void main() {
  late AppDatabase db;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
  });

  tearDown(() async {
    await db.close();
  });

  test('initial schema seeds default settings with no default categories', () async {
    final settings = await db.getSettings();
    expect(settings.id, 1);
    expect(settings.currencySymbol, '₹');
    expect(settings.currencyCode, 'INR');
    expect(settings.onboardingCompleted, isFalse);

    final cats = await db.select(db.categories).get();
    expect(cats, isEmpty);
  });

  test('markRecurringBillPaid and undo revert both bill status and expense', () async {
    final billId = await db.addRecurringBill(
      title: 'Mobile Recharge',
      amount: 299,
      dueDay: 5,
    );
    var bills = await db.select(db.recurringBills).get();
    expect(bills.length, 1);
    expect(bills.first.id, billId);
    expect(bills.first.lastPaidMonth, isNull);

    final txId = await db.markRecurringBillPaid(
      bill: bills.first,
      monthKey: '2026-12',
      currencyCode: 'INR',
    );
    bills = await db.select(db.recurringBills).get();
    expect(bills.first.lastPaidMonth, '2026-12');
    expect((await db.getAllTransactions()).length, 1);

    await db.undoMarkRecurringBillPaid(
      billId: billId,
      previousPaidMonth: null,
      createdTransactionId: txId,
    );
    bills = await db.select(db.recurringBills).get();
    expect(bills.first.lastPaidMonth, isNull);
    expect(await db.getAllTransactions(), isEmpty);
  });

  test('supports custom currency symbol/code without API', () async {
    await db.updateCurrency(symbol: 'CHF ', code: 'chf');
    final settings = await db.getSettings();
    expect(settings.currencySymbol, 'CHF');
    expect(settings.currencyCode, 'CHF');
  });

  test('completing onboarding persists currency, target, and theme', () async {
    await db.completeOnboarding(
      currencySymbol: 'Rs',
      currencyCode: 'npr',
      monthlyTarget: 42000,
      themePalette: 'obsidianGold',
    );

    final settings = await db.getSettings();
    expect(settings.onboardingCompleted, isTrue);
    expect(settings.currencySymbol, 'Rs');
    expect(settings.currencyCode, 'NPR');
    expect(settings.monthlyTarget, 42000);
    expect(settings.themePalette, 'obsidianGold');
  });

  test('formatMoney formats integers, decimals, negatives, and custom symbols', () {
    expect(formatMoney(25000, '₹'), '₹25,000');
    expect(formatMoney(1234.5, '\$'), '\$1,234.50');
    expect(formatMoney(-500, 'Rs '), '-Rs 500');
  });
}
