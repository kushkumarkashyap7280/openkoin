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
      themeMode: 'light',
    );
    expect(midMonth.dailyUsedPct, 50);
    expect(midMonth.dailyLeftPct, 50);
    expect(midMonth.dailyStatus, 'ok');
    expect(midMonth.streakDays, 1);
    expect(midMonth.themeMode, 'light');
    expect(midMonth.heatmapLabels, 'SEP,OCT,NOV,DEC');
  });

  test('computes streak, 7-day strip, and 4-month heatmap with zero amount leaks',
      () {
    final now = DateTime(2026, 12, 31);
    final payload = buildHomeWidgetPayload(
      monthlyTarget: 31000, // 1000/day
      bills: const [],
      allTransactions: [
        _tx(id: 1, amount: 600, date: DateTime(2026, 11, 29)), // g
        _tx(id: 2, amount: 900, date: DateTime(2026, 12, 28)), // w
        _tx(id: 3, amount: 400, date: DateTime(2026, 12, 29)), // g
        _tx(id: 4, amount: 500, date: DateTime(2026, 12, 30)), // g
        _tx(id: 5, amount: 300, date: DateTime(2026, 12, 31)), // g*
      ],
      now: now,
      trackingStartDate: DateTime(2026, 11, 29),
      themeMode: 'invalid_fallback',
    );

    // Nov 29 through Dec 31 inclusive = 33 consecutive on-track/zero-spend days
    expect(payload.streakDays, 33);
    expect(payload.monthWarnDays, 1);
    expect(payload.monthDaysInMonth, 31);
    expect(payload.monthDaysLeft, 1);
    expect(payload.themeMode, 'dark');

    // Week strip for Mon Dec 28 .. Sun Jan 3
    final week = payload.weekStatusCsv.split(',');
    expect(week.length, 7);
    expect(week[0], 'M:w');
    expect(week[1], 'T:g');
    expect(week[2], 'W:g');
    expect(week[3], 'T:g*'); // Thu Dec 31 = today
    expect(week[4], 'F:f');

    // 4-month heatmap blocks: SEP(30), OCT(31), NOV(30), DEC(31)
    expect(payload.heatmapLabels, 'SEP,OCT,NOV,DEC');
    final blocks = payload.heatmapCsv.split('|');
    expect(blocks.length, 4);
    expect(blocks[0].split(',').length, 30);
    expect(blocks[1].split(',').length, 31);
    expect(blocks[2].split(',').length, 30);
    expect(blocks[3].split(',').length, 31);
    expect(blocks[2].split(',')[27], 'p'); // Nov 28 (before tracking started)
    expect(blocks[2].split(',')[28], 'g'); // Nov 29
    expect(blocks[3].split(',')[26], 'n'); // Dec 27 (zero spend tracked day)
    expect(blocks[3].split(',')[30], 'g*'); // Dec 31 = today

    // An over-limit day on Dec 27 breaks the streak to 4 days (Dec 28..31)
    final withOver = buildHomeWidgetPayload(
      monthlyTarget: 31000,
      bills: const [],
      allTransactions: [
        _tx(id: 1, amount: 600, date: DateTime(2026, 11, 29)),
        _tx(id: 2, amount: 1500, date: DateTime(2026, 12, 27)), // r
        _tx(id: 3, amount: 900, date: DateTime(2026, 12, 28)), // w
        _tx(id: 4, amount: 400, date: DateTime(2026, 12, 29)), // g
        _tx(id: 5, amount: 500, date: DateTime(2026, 12, 30)), // g
        _tx(id: 6, amount: 300, date: DateTime(2026, 12, 31)), // g*
      ],
      now: now,
      trackingStartDate: DateTime(2026, 11, 29),
    );
    expect(withOver.streakDays, 4);

    // Zero raw currency leakage
    final rawValues = payload.toSharedPrefsMap().values.join(' ');
    expect(rawValues, isNot(contains('₹')));
    expect(rawValues, isNot(contains('31000')));
  });
}
