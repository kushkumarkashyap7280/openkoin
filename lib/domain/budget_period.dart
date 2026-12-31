import 'dart:math' as math;

enum BudgetPeriodMode {
  daily('Daily'),
  weekly('Weekly'),
  monthly('Monthly'),
  custom('Custom');

  const BudgetPeriodMode(this.label);
  final String label;
}

class BudgetPeriodConfig {
  const BudgetPeriodConfig({
    this.mode = BudgetPeriodMode.monthly,
    this.customStart,
    this.customEnd,
    this.autoRepeat = true,
  });

  final BudgetPeriodMode mode;
  final DateTime? customStart;
  final DateTime? customEnd;
  final bool autoRepeat;

  BudgetPeriodConfig copyWith({
    BudgetPeriodMode? mode,
    DateTime? customStart,
    DateTime? customEnd,
    bool? autoRepeat,
  }) {
    return BudgetPeriodConfig(
      mode: mode ?? this.mode,
      customStart: customStart ?? this.customStart,
      customEnd: customEnd ?? this.customEnd,
      autoRepeat: autoRepeat ?? this.autoRepeat,
    );
  }
}

class ActiveBudgetRange {
  const ActiveBudgetRange({
    required this.start,
    required this.end,
    required this.label,
  });

  final DateTime start; // inclusive (00:00:00)
  final DateTime end; // inclusive (23:59:59)
  final String label;

  bool contains(DateTime date) {
    return !date.isBefore(start) && !date.isAfter(end);
  }

  int daysLeft(DateTime reference) {
    final today = DateTime(reference.year, reference.month, reference.day);
    final endDay = DateTime(end.year, end.month, end.day);
    return math.max(1, endDay.difference(today).inDays + 1);
  }

  int get totalDays {
    final startDay = DateTime(start.year, start.month, start.day);
    final endDay = DateTime(end.year, end.month, end.day);
    return math.max(1, endDay.difference(startDay).inDays + 1);
  }
}

String _shortDate(DateTime d) {
  const months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];
  return '${d.day} ${months[d.month - 1]}';
}

/// Resolves the active inclusive budget date window for [config] relative to [now].
///
/// When [trackingStartDate] falls inside the current monthly or weekly window,
/// the period starts on [trackingStartDate] so mid-month starters aren't
/// penalized for days before they began using OpenKoin.
ActiveBudgetRange resolveBudgetRange(
  BudgetPeriodConfig config, {
  DateTime? now,
  DateTime? trackingStartDate,
}) {
  final ref = now ?? DateTime.now();
  final today = DateTime(ref.year, ref.month, ref.day);
  final startFloor = trackingStartDate == null
      ? null
      : DateTime(
          trackingStartDate.year,
          trackingStartDate.month,
          trackingStartDate.day,
        );

  switch (config.mode) {
    case BudgetPeriodMode.daily:
      final end = DateTime(today.year, today.month, today.day, 23, 59, 59);
      return ActiveBudgetRange(
        start: today,
        end: end,
        label: 'Today (${_shortDate(today)})',
      );

    case BudgetPeriodMode.monthly:
      var start = DateTime(ref.year, ref.month, 1);
      final lastDay = DateTime(ref.year, ref.month + 1, 0);
      if (startFloor != null &&
          startFloor.isAfter(start) &&
          !startFloor.isAfter(lastDay)) {
        start = startFloor;
      }
      final end = DateTime(lastDay.year, lastDay.month, lastDay.day, 23, 59, 59);
      return ActiveBudgetRange(
        start: start,
        end: end,
        label: start == lastDay
            ? _shortDate(start)
            : '${_shortDate(start)} – ${_shortDate(lastDay)}',
      );

    case BudgetPeriodMode.weekly:
      var start = today.subtract(Duration(days: today.weekday - 1));
      final lastDay = start.add(const Duration(days: 6));
      if (startFloor != null &&
          startFloor.isAfter(start) &&
          !startFloor.isAfter(lastDay)) {
        start = startFloor;
      }
      final end = DateTime(lastDay.year, lastDay.month, lastDay.day, 23, 59, 59);
      return ActiveBudgetRange(
        start: start,
        end: end,
        label: start == lastDay
            ? 'Week: ${_shortDate(start)}'
            : 'Week: ${_shortDate(start)} – ${_shortDate(lastDay)}',
      );

    case BudgetPeriodMode.custom:
      final rawStart = config.customStart ?? today;
      final rawEnd = config.customEnd ?? today.add(const Duration(days: 13));
      var s = DateTime(rawStart.year, rawStart.month, rawStart.day);
      var e = DateTime(rawEnd.year, rawEnd.month, rawEnd.day);
      if (e.isBefore(s)) {
        final tmp = s;
        s = e;
        e = tmp;
      }

      if (config.autoRepeat && today.isAfter(e)) {
        final spanDays = e.difference(s).inDays + 1;
        final daysSinceStart = today.difference(s).inDays;
        final cycles = daysSinceStart ~/ spanDays;
        s = s.add(Duration(days: cycles * spanDays));
        e = s.add(Duration(days: spanDays - 1));
      }

      final end = DateTime(e.year, e.month, e.day, 23, 59, 59);
      return ActiveBudgetRange(
        start: s,
        end: end,
        label: '${_shortDate(s)} – ${_shortDate(e)}',
      );
  }
}
