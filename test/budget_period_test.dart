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

  test('daily range spans only today', () {
    final range = resolveBudgetRange(
      const BudgetPeriodConfig(mode: BudgetPeriodMode.daily),
      now: DateTime(2026, 12, 31, 14),
    );
    expect(range.start, DateTime(2026, 12, 31));
    expect(range.totalDays, 1);
    expect(range.daysLeft(DateTime(2026, 12, 31)), 1);
  });

  test('monthly range clamps start to trackingStartDate inside first month', () {
    final rangeDec = resolveBudgetRange(
      const BudgetPeriodConfig(mode: BudgetPeriodMode.monthly),
      now: DateTime(2026, 12, 31),
      trackingStartDate: DateTime(2026, 12, 22),
    );
    expect(rangeDec.start, DateTime(2026, 12, 22));
    expect(rangeDec.totalDays, 10);

    // Next month restores the full 1 Jan – 31 Jan window automatically
    final rangeJan = resolveBudgetRange(
      const BudgetPeriodConfig(mode: BudgetPeriodMode.monthly),
      now: DateTime(2027, 1, 5),
      trackingStartDate: DateTime(2026, 12, 22),
    );
    expect(rangeJan.start, DateTime(2027, 1, 1));
    expect(rangeJan.totalDays, 31);
  });
}
