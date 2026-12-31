import 'package:flutter_test/flutter_test.dart';
import 'package:openkoin/data/database/app_database.dart';
import 'package:openkoin/domain/analytics_service.dart';
import 'package:openkoin/domain/excel_service.dart';
import 'package:openkoin/domain/ledger_calculator.dart';
import 'package:openkoin/domain/updater_service.dart';

void main() {
  test('People ledger computes credit, debit, and partial settlements', () {
    final p1 = PeopleData(
      id: 1,
      name: 'Rahul',
      phone: '',
      fromContacts: false,
      createdAt: DateTime(2026, 12, 1),
    );
    final p2 = PeopleData(
      id: 2,
      name: 'Priya',
      phone: '',
      fromContacts: false,
      createdAt: DateTime(2026, 12, 1),
    );

    final summary = calculateLedgerSummary(
      people: [p1, p2],
      entries: [
        LedgerEntry(
          id: 1,
          personId: 1,
          type: 'credit',
          amount: 2000,
          currencyCode: 'INR',
          note: '',
          createdAt: DateTime(2026, 12, 2),
        ),
        LedgerEntry(
          id: 2,
          personId: 1,
          type: 'settlement',
          amount: 800,
          currencyCode: 'INR',
          note: '',
          createdAt: DateTime(2026, 12, 5),
        ),
        LedgerEntry(
          id: 3,
          personId: 2,
          type: 'debit',
          amount: 900,
          currencyCode: 'INR',
          note: '',
          createdAt: DateTime(2026, 12, 6),
        ),
      ],
    );

    expect(summary.totalToReceive, 1200);
    expect(summary.totalToPay, 900);
    expect(summary.overallNet, 300);
  });

  test('Excel round-trip export & strict validation detect duplicates & headers', () {
    final settings = const AppSetting(
      id: 1,
      currencySymbol: '₹',
      currencyCode: 'INR',
      monthlyTarget: 25000,
      monthStartDay: 1,
      themePalette: 'midnightAurora',
      onboardingCompleted: true,
      appLockEnabled: false,
      appLockBiometricEnabled: false,
      appLockTimeoutSeconds: 0,
      budgetPeriodMode: 'monthly',
      budgetAutoRepeat: true,
    );
    final cat = const Category(
      id: 1,
      name: 'Daily Food',
      iconKey: 'food',
      colorHex: '#38BDF8',
      allocationType: 'fixed',
      allocationValue: 6000,
      rollover: false,
      isArchived: false,
      sortOrder: 0,
    );
    final tx = Transaction(
      id: 1,
      type: 'expense',
      amount: 180,
      currencyCode: 'INR',
      categoryId: 1,
      paymentMode: 'UPI',
      date: DateTime(2026, 12, 10),
      note: 'Lunch',
      createdAt: DateTime(2026, 12, 10),
    );

    final bytes = exportFullWorkbook(
      settings: settings,
      categories: [cat],
      transactions: [tx],
      people: const [],
      ledgerEntries: const [],
    );

    final report = validateAndParseWorkbook(
      bytes,
      existingTransactions: [tx],
    );
    expect(report.hasErrors, isFalse);
    expect(report.validExpenses.length, 1);
    expect(report.validExpenses.first.amount, 180);
    expect(report.duplicateCount, 1);
  });

  test('Blank Excel template parses cleanly with zero errors', () {
    final bytes = buildBlankTemplateWorkbook(currencyCode: 'USD');
    final report = validateAndParseWorkbook(bytes, existingTransactions: const []);
    expect(report.hasErrors, isFalse);
    expect(report.validExpenses.length, 1);
    expect(report.validExpenses.first.currencyCode, 'USD');
  });

  test('Analytics snapshot splits categories, modes, and weeks accurately', () {
    final cat = const Category(
      id: 1,
      name: 'Food',
      iconKey: 'food',
      colorHex: '#38BDF8',
      allocationType: 'fixed',
      allocationValue: 5000,
      rollover: false,
      isArchived: false,
      sortOrder: 0,
    );
    final snap = buildAnalyticsSnapshot(
      categories: [cat],
      elapsedDays: 4,
      hasPreviousPeriod: true,
      previousTransactions: [
        Transaction(
          id: 99,
          type: 'expense',
          amount: 550,
          currencyCode: 'INR',
          categoryId: 1,
          paymentMode: 'Cash',
          date: DateTime(2026, 11, 10),
          note: '',
          createdAt: DateTime(2026, 11, 10),
        ),
      ],
      transactions: [
        Transaction(
          id: 0,
          type: 'income',
          amount: 1000,
          currencyCode: 'INR',
          categoryId: null,
          paymentMode: 'UPI',
          date: DateTime(2026, 12, 1),
          note: 'Pay',
          createdAt: DateTime(2026, 12, 1),
        ),
        Transaction(
          id: 1,
          type: 'expense',
          amount: 300,
          currencyCode: 'INR',
          categoryId: 1,
          paymentMode: 'UPI',
          date: DateTime(2026, 12, 2),
          note: '',
          createdAt: DateTime(2026, 12, 2),
        ),
        Transaction(
          id: 2,
          type: 'expense',
          amount: 100,
          currencyCode: 'INR',
          categoryId: null,
          paymentMode: 'Cash',
          date: DateTime(2026, 12, 16),
          note: '',
          createdAt: DateTime(2026, 12, 16),
        ),
      ],
    );

    expect(snap.totalIncome, 1000);
    expect(snap.totalExpense, 400);
    expect(snap.netSaved, 600);
    expect(snap.dailyAverage, 100);
    expect(snap.previousExpense, 550);
    expect(snap.expenseDelta, -150);
    expect(snap.categorySlices.first.name, 'Food');
    expect(snap.categorySlices.first.colorHex, '#38BDF8');
    expect(snap.categorySlices.first.share, 0.75);
    expect(snap.categorySlices.last.name, 'Uncategorized');
    expect(snap.paymentModeSplit['UPI'], 0.75);
    expect(snap.paymentModeAmounts['UPI'], 300);
    expect(snap.paymentModeSplit['Cash'], 0.25);
    expect(snap.paymentModeAmounts['Cash'], 100);
    expect(snap.weeklySpend[0], 300);
    expect(snap.weeklySpend[2], 100);
  });

  test('isVersionNewer compares semantic version and build numbers', () {
    expect(
      isVersionNewer(currentVersion: '1.0.0', currentBuild: 1, latestVersion: '1.0.1'),
      isTrue,
    );
    expect(
      isVersionNewer(
        currentVersion: '1.0.0',
        currentBuild: 1,
        latestVersion: '1.0.0',
        latestBuild: 2,
      ),
      isTrue,
    );
    expect(
      isVersionNewer(
        currentVersion: '1.2.0',
        currentBuild: 4,
        latestVersion: '1.1.9',
        latestBuild: 9,
      ),
      isFalse,
    );
  });
}
