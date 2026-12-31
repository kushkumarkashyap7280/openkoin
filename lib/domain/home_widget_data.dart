import '../data/database/app_database.dart';
import 'budget_calculator.dart';

const List<String> _kMonthNames = [
  'January',
  'February',
  'March',
  'April',
  'May',
  'June',
  'July',
  'August',
  'September',
  'October',
  'November',
  'December',
];

/// Status code for a single day cell in the Monthly Calendar Android widget.
/// - `e`: empty padding cell outside the month
/// - `f`: future day
/// - `n`: no spending recorded
/// - `g`: under 80% of daily limit (on track)
/// - `w`: 80%–99.9% of daily limit (near limit)
/// - `r`: 100%+ of daily limit (over limit)
class HomeWidgetPayload {
  const HomeWidgetPayload({
    required this.dailyUsedPct,
    required this.dailyLeftPct,
    required this.dailyProgress,
    required this.dailyStatus,
    required this.dailyHeadline,
    required this.dailySubline,
    required this.monthTitle,
    required this.monthUsedPct,
    required this.monthOnTrackDays,
    required this.monthOverDays,
    required this.monthSummary,
    required this.monthDaysCsv,
  });

  final int dailyUsedPct;
  final int dailyLeftPct;
  final int dailyProgress;
  final String dailyStatus;
  final String dailyHeadline;
  final String dailySubline;

  final String monthTitle;
  final int monthUsedPct;
  final int monthOnTrackDays;
  final int monthOverDays;
  final String monthSummary;

  /// 42 comma-separated Monday-first cells formatted as `<day>:<status>[*]`.
  final String monthDaysCsv;

  Map<String, Object> toSharedPrefsMap() => {
        'daily_used_pct': dailyUsedPct,
        'daily_left_pct': dailyLeftPct,
        'daily_progress': dailyProgress,
        'daily_status': dailyStatus,
        'daily_headline': dailyHeadline,
        'daily_subline': dailySubline,
        'month_title': monthTitle,
        'month_used_pct': monthUsedPct,
        'month_on_track_days': monthOnTrackDays,
        'month_over_days': monthOverDays,
        'month_summary': monthSummary,
        'month_days_csv': monthDaysCsv,
      };
}

/// Builds privacy-safe (percentage-only, zero currency amounts) payloads for
/// the Daily Limit and Monthly Calendar Android home-screen widgets.
HomeWidgetPayload buildHomeWidgetPayload({
  required double monthlyTarget,
  required List<RecurringBill> bills,
  required List<Transaction> allTransactions,
  required DateTime now,
  DateTime? trackingStartDate,
}) {
  final today = DateTime(now.year, now.month, now.day);
  final daysInMonth = DateTime(now.year, now.month + 1, 0).day;
  final monthKey = '${now.year}-${now.month.toString().padLeft(2, '0')}';
  final unpaidBillsTotal = computeUnpaidBillsTotal(bills, monthKey);
  final startFloor = trackingStartDate == null
      ? null
      : DateTime(
          trackingStartDate.year,
          trackingStartDate.month,
          trackingStartDate.day,
        );
  final firstOfMonth = DateTime(now.year, now.month, 1);
  final lastOfMonth = DateTime(now.year, now.month, daysInMonth);
  final effectiveStart = (startFloor != null &&
          startFloor.isAfter(firstOfMonth) &&
          !startFloor.isAfter(lastOfMonth))
      ? startFloor
      : firstOfMonth;
  final effectiveTotalDays =
      (lastOfMonth.difference(effectiveStart).inDays + 1).clamp(1, daysInMonth);
  final dailyLimit = monthlyTarget <= 0
      ? 0.0
      : computeSpendableDailyLimit(
          target: monthlyTarget,
          unpaidBillsTotal: unpaidBillsTotal,
          totalDays: effectiveTotalDays,
        );
  final daysLeft = (daysInMonth - now.day + 1).clamp(1, daysInMonth);

  final spentByDay = <int, double>{};
  double monthSpent = 0;
  DateTime? earliestTxDate;

  for (final tx in allTransactions) {
    final d = DateTime(tx.date.year, tx.date.month, tx.date.day);
    if (earliestTxDate == null || d.isBefore(earliestTxDate)) {
      earliestTxDate = d;
    }
    if (tx.type == 'income') continue;
    if (tx.date.year == now.year && tx.date.month == now.month) {
      spentByDay[tx.date.day] = (spentByDay[tx.date.day] ?? 0) + tx.amount;
      monthSpent += tx.amount;
    }
  }

  // Daily percentages
  final todaySpent = spentByDay[now.day] ?? 0;
  final int dailyUsedPct;
  final int dailyLeftPct;
  final int dailyProgress;
  final String dailyStatus;
  final String dailyHeadline;
  final String dailySubline;

  if (monthlyTarget <= 0) {
    dailyUsedPct = 0;
    dailyLeftPct = 0;
    dailyProgress = 0;
    dailyStatus = 'idle';
    dailyHeadline = 'No limit set';
    dailySubline = 'Open app to add a limit • $daysLeft d left';
  } else if (dailyLimit <= 0) {
    dailyUsedPct = todaySpent > 0 ? 100 : 0;
    dailyLeftPct = 0;
    dailyProgress = todaySpent > 0 ? 100 : 0;
    dailyStatus = todaySpent > 0 ? 'over' : 'idle';
    dailyHeadline = todaySpent > 0 ? 'Over limit' : '0% used';
    dailySubline = 'No spendable limit • $daysLeft d left';
  } else {
    final ratio = todaySpent / dailyLimit;
    dailyUsedPct = (ratio * 100).round().clamp(0, 999);
    dailyLeftPct = (100 - dailyUsedPct).clamp(0, 100);
    dailyProgress = dailyUsedPct.clamp(0, 100);

    if (dailyUsedPct > 100) {
      final overBy = dailyUsedPct - 100;
      dailyStatus = 'over';
      dailyHeadline = '$overBy% over';
      dailySubline = '$dailyUsedPct% used today • $daysLeft d left';
    } else if (dailyUsedPct >= 80) {
      dailyStatus = 'warn';
      dailyHeadline = '$dailyLeftPct% left';
      dailySubline = '$dailyUsedPct% used today • $daysLeft d left';
    } else {
      dailyStatus = 'ok';
      dailyHeadline = '$dailyLeftPct% left';
      dailySubline = '$dailyUsedPct% used today • $daysLeft d left';
    }
  }

  // Monthly budget used %
  final monthUsedPct = monthlyTarget <= 0
      ? 0
      : ((monthSpent / monthlyTarget) * 100).round().clamp(0, 999);

  // Build 42-cell Monday-first calendar grid
  final leadingEmpty = firstOfMonth.weekday - 1; // Monday = 1 -> 0 empty
  final cells = <String>[];
  int onTrack = 0;
  int overDays = 0;

  for (int i = 0; i < 42; i++) {
    final dayNum = i - leadingEmpty + 1;
    if (dayNum < 1 || dayNum > daysInMonth) {
      cells.add('0:e');
      continue;
    }

    final cellDate = DateTime(now.year, now.month, dayNum);
    final isToday = cellDate == today;
    String status;

    if (cellDate.isAfter(today)) {
      status = 'f';
    } else if (startFloor != null && cellDate.isBefore(startFloor)) {
      status = 'f';
    } else if (earliestTxDate == null || cellDate.isBefore(earliestTxDate)) {
      status = 'f';
    } else {
      final daySpent = spentByDay[dayNum] ?? 0;
      if (daySpent <= 0) {
        status = 'n';
        onTrack++;
      } else if (dailyLimit <= 0) {
        status = 'r';
        overDays++;
      } else {
        final pct = (daySpent / dailyLimit) * 100;
        if (pct > 100) {
          status = 'r';
          overDays++;
        } else if (pct >= 80) {
          status = 'w';
          onTrack++;
        } else {
          status = 'g';
          onTrack++;
        }
      }
    }

    cells.add('$dayNum:$status${isToday ? '*' : ''}');
  }

  final monthTitle = '${_kMonthNames[now.month - 1]} ${now.year}';
  final monthSummary =
      '$onTrack on track • $overDays over • $monthUsedPct% used';

  return HomeWidgetPayload(
    dailyUsedPct: dailyUsedPct,
    dailyLeftPct: dailyLeftPct,
    dailyProgress: dailyProgress,
    dailyStatus: dailyStatus,
    dailyHeadline: dailyHeadline,
    dailySubline: dailySubline,
    monthTitle: monthTitle,
    monthUsedPct: monthUsedPct,
    monthOnTrackDays: onTrack,
    monthOverDays: overDays,
    monthSummary: monthSummary,
    monthDaysCsv: cells.join(','),
  );
}
