import 'package:flutter_test/flutter_test.dart';
import 'package:openkoin/domain/budget_period.dart';

void main() {
  test('monthly range spans first to last day of current month', () {
    final range = resolveBudgetRange(
      const BudgetPeriodConfig(mode: BudgetPeriodMode.monthly),
      now: DateTime(2026, 12, 29),
    );
    expect(range.start, DateTime(2026, 12, 1));
    expect(range.end.day, 31);
    expect(range.daysLeft(DateTime(2026, 12, 29)), 3);
  });

  test('weekly range spans Monday to Sunday', () {
    // 2026-12-29 is Tuesday
    final range = resolveBudgetRange(
      const BudgetPeriodConfig(mode: BudgetPeriodMode.weekly),
      now: DateTime(2026, 12, 29),
    );
    expect(range.start, DateTime(2026, 12, 28));
    expect(range.end.day, 3); // Jan 3, 2027
    expect(range.totalDays, 7);
    expect(range.daysLeft(DateTime(2026, 12, 29)), 6);
  });

  test('custom range auto-repeats forward after end date', () {
    final range = resolveBudgetRange(
      BudgetPeriodConfig(
        mode: BudgetPeriodMode.custom,
        customStart: DateTime(2026, 12, 1),
        customEnd: DateTime(2026, 12, 10), // 10-day cycle
        autoRepeat: true,
      ),
      now: DateTime(2026, 12, 15),
    );
    expect(range.start, DateTime(2026, 12, 11));
    expect(range.end.day, 20);
    expect(range.contains(DateTime(2026, 12, 15)), isTrue);
  });
}
