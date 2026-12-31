import 'package:flutter_test/flutter_test.dart';
import 'package:openkoin/data/database/app_database.dart';
import 'package:openkoin/domain/home_widget_data.dart';

Transaction _tx({
  required int id,
  required double amount,
  required DateTime date,
  String type = 'expense',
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
  test('builds percentage-only daily and monthly calendar payloads', () {
    // December 2026 starts on Tuesday (weekday 2 -> 1 leading empty cell)
    final now = DateTime(2026, 12, 4, 12);
    final payload = buildHomeWidgetPayload(
      monthlyTarget: 31000, // 1000 / day for 31 days
      bills: const [],
      allTransactions: [
        _tx(id: 1, amount: 500, date: DateTime(2026, 12, 1)), // 50% -> g
        _tx(id: 2, amount: 850, date: DateTime(2026, 12, 2)), // 85% -> w
        _tx(id: 3, amount: 1400, date: DateTime(2026, 12, 3)), // 140% -> r
        _tx(id: 4, amount: 400, date: DateTime(2026, 12, 4)), // 40% -> g*
        _tx(id: 5, amount: 5000, date: DateTime(2026, 12, 4), type: 'income'),
        // Previous month ignored
        _tx(id: 6, amount: 9000, date: DateTime(2026, 11, 20)),
      ],
      now: now,
    );

    // Daily (day 4: 400 / 1000 = 40% used, 60% left)
    expect(payload.dailyUsedPct, 40);
    expect(payload.dailyLeftPct, 60);
    expect(payload.dailyProgress, 40);
    expect(payload.dailyStatus, 'ok');
    expect(payload.dailyHeadline, '60% left');
    expect(payload.dailySubline, '40% used today • 28 d left');

    // Never leaks currency symbols or raw amounts
    final map = payload.toSharedPrefsMap();
    expect(map.values.join(' '), isNot(contains('₹')));
    expect(map.values.join(' '), isNot(contains('31000')));

    // Monthly calendar
    expect(payload.monthTitle, 'December 2026');
    expect(payload.monthUsedPct, 10); // 3150 / 31000 = 10.16% -> 10%
    expect(payload.monthOnTrackDays, 3); // days 1, 2, 4
    expect(payload.monthOverDays, 1); // day 3
    expect(payload.monthSummary, '3 on track • 1 over • 10% used');

    final cells = payload.monthDaysCsv.split(',');
    expect(cells.length, 42);
    expect(cells[0], '0:e'); // Monday padding
    expect(cells[1], '1:g');
    expect(cells[2], '2:w');
    expect(cells[3], '3:r');
    expect(cells[4], '4:g*'); // Today
    expect(cells[5], '5:f'); // Future
    expect(cells[31], '31:f');
    expect(cells[32], '0:e');
  });

  test('fresh install with no transactions shows zero on-track days', () {
    final payload = buildHomeWidgetPayload(
      monthlyTarget: 31000,
      bills: const [],
      allTransactions: const [],
      now: DateTime(2026, 12, 15),
    );

    expect(payload.monthOnTrackDays, 0);
    expect(payload.monthOverDays, 0);
    expect(payload.monthUsedPct, 0);
    expect(payload.monthSummary, '0 on track • 0 over • 0% used');
  });

  test('marks over-budget day status accurately', () {
    final payload = buildHomeWidgetPayload(
      monthlyTarget: 31000,
      bills: const [],
      allTransactions: [
        _tx(id: 1, amount: 1250, date: DateTime(2026, 12, 10)),
      ],
      now: DateTime(2026, 12, 10),
    );

    expect(payload.dailyStatus, 'over');
    expect(payload.dailyUsedPct, 125);
    expect(payload.dailyLeftPct, 0);
    expect(payload.dailyProgress, 100);
    expect(payload.dailyHeadline, '25% over');
  });

  test('shows No limit set and clamps pre-start days when trackingStartDate is set', () {
    final noLimit = buildHomeWidgetPayload(
      monthlyTarget: 0,
      bills: const [],
      allTransactions: [
        _tx(id: 1, amount: 300, date: DateTime(2026, 12, 31)),
      ],
      now: DateTime(2026, 12, 31),
      trackingStartDate: DateTime(2026, 12, 31),
    );
    expect(noLimit.dailyStatus, 'idle');
    expect(noLimit.dailyHeadline, 'No limit set');

    // Started Dec 22 -> 10 remaining days in Dec, so ₹5,000 target = ₹500/day
    final midMonth = buildHomeWidgetPayload(
      monthlyTarget: 5000,
      bills: const [],
      allTransactions: [
        _tx(id: 1, amount: 250, date: DateTime(2026, 12, 22)),
      ],
      now: DateTime(2026, 12, 22),
      trackingStartDate: DateTime(2026, 12, 22),
    );
    expect(midMonth.dailyUsedPct, 50);
    expect(midMonth.dailyLeftPct, 50);
    expect(midMonth.dailyStatus, 'ok');
  });
}
