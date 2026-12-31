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

/// Status code for a single day cell in the Monthly Calendar and 4-Month Heatmap widgets.
/// - `e`: empty padding cell outside the month
/// - `f`: future day or before tracking started
/// - `p`: before tracking started / untracked in history
/// - `n`: no spending recorded (tracked day with zero spend)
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
    required this.monthWarnDays,
    required this.monthDaysInMonth,
    required this.monthDaysTracked,
    required this.monthDaysLeft,
    required this.monthSummary,
    required this.monthDaysCsv,
    required this.streakDays,
    required this.weekStatusCsv,
    required this.heatmapLabels,
    required this.heatmapStartWeekdays,
    required this.heatmapCsv,
    required this.themeMode,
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
  final int monthWarnDays;
  final int monthDaysInMonth;
  final int monthDaysTracked;
  final int monthDaysLeft;
  final String monthSummary;

  /// 42 comma-separated Monday-first cells formatted as `<day>:<status>[*]`.
  final String monthDaysCsv;

  /// Current consecutive on-track day streak.
  final int streakDays;

  /// 7 comma-separated Monday–Sunday cells formatted as `<label>:<status>[*]`.
  final String weekStatusCsv;

  /// 4 comma-separated short uppercase month labels ending with current month (e.g. `SEP,OCT,NOV,DEC`).
  final String heatmapLabels;

  /// 4 comma-separated Monday-based weekday indexes (`0`=Mon..`6`=Sun) for the 1st of each month.
  final String heatmapStartWeekdays;

  /// 4 pipe-separated months of comma-separated day status codes (`g/w/r/n/p/f`, `*` on today).
  final String heatmapCsv;

  /// Widget theme preference: `'dark'`, `'light'`, or `'system'`.
  final String themeMode;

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
        'month_warn_days': monthWarnDays,
        'month_days_in_month': monthDaysInMonth,
        'month_days_tracked': monthDaysTracked,
        'month_days_left': monthDaysLeft,
        'month_summary': monthSummary,
        'month_days_csv': monthDaysCsv,
        'streak_days': streakDays,
        'week_status_csv': weekStatusCsv,
        'heatmap_labels': heatmapLabels,
        'heatmap_start_weekdays': heatmapStartWeekdays,
        'heatmap_csv': heatmapCsv,
        'widget_theme_mode': themeMode,
      };
}

const List<String> _kShortMonthNames = [
  'JAN',
  'FEB',
  'MAR',
  'APR',
  'MAY',
  'JUN',
  'JUL',
  'AUG',
  'SEP',
  'OCT',
  'NOV',
  'DEC',
];

const List<String> _kWeekDayLabels = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

/// Builds privacy-safe (percentage/count-only, zero currency amounts) payloads for
/// the OpenKoin Today and Progress Heatmap Android home-screen widgets.
HomeWidgetPayload buildHomeWidgetPayload({
  required double monthlyTarget,
  required List<RecurringBill> bills,
  required List<Transaction> allTransactions,
  required DateTime now,
  DateTime? trackingStartDate,
  String themeMode = 'dark',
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

  // Aggregate expenses by exact calendar date across the entire 4-month window
  final spentByDate = <DateTime, double>{};
  final spentByDay = <int, double>{};
  double monthSpent = 0;
  DateTime? earliestTxDate;

  for (final tx in allTransactions) {
    final d = DateTime(tx.date.year, tx.date.month, tx.date.day);
    if (earliestTxDate == null || d.isBefore(earliestTxDate)) {
      earliestTxDate = d;
    }
    if (tx.type == 'income') continue;
    spentByDate[d] = (spentByDate[d] ?? 0) + tx.amount;
    if (tx.date.year == now.year && tx.date.month == now.month) {
      spentByDay[tx.date.day] = (spentByDay[tx.date.day] ?? 0) + tx.amount;
      monthSpent += tx.amount;
    }
  }

  String statusForDate(DateTime cellDate) {
    if (cellDate.isAfter(today)) return 'f';
    if (startFloor != null && cellDate.isBefore(startFloor)) return 'f';
    if (earliestTxDate == null || cellDate.isBefore(earliestTxDate)) return 'f';
    final daySpent = spentByDate[cellDate] ?? 0;
    if (daySpent <= 0) return 'n';
    if (monthlyTarget <= 0) return 'g';
    if (dailyLimit <= 0) return 'r';
    final pct = (daySpent / dailyLimit) * 100;
    if (pct > 100) return 'r';
    if (pct >= 80) return 'w';
    return 'g';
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

  // Build 42-cell Monday-first calendar grid for current month
  final leadingEmpty = firstOfMonth.weekday - 1; // Monday = 1 -> 0 empty
  final cells = <String>[];
  int onTrack = 0;
  int warnDays = 0;
  int overDays = 0;
  int trackedDays = 0;

  for (int i = 0; i < 42; i++) {
    final dayNum = i - leadingEmpty + 1;
    if (dayNum < 1 || dayNum > daysInMonth) {
      cells.add('0:e');
      continue;
    }

    final cellDate = DateTime(now.year, now.month, dayNum);
    final isToday = cellDate == today;
    final status = statusForDate(cellDate);

    if (status != 'f') {
      trackedDays++;
      if (status == 'r') {
        overDays++;
      } else {
        onTrack++;
        if (status == 'w') warnDays++;
      }
    }

    cells.add('$dayNum:$status${isToday ? '*' : ''}');
  }

  // Calculate current consecutive on-track streak ending at today
  int streakDays = 0;
  var cursor = today;
  for (int i = 0; i < 120; i++) {
    final s = statusForDate(cursor);
    if (s == 'g' || s == 'w' || s == 'n') {
      streakDays++;
      cursor = cursor.subtract(const Duration(days: 1));
    } else {
      break;
    }
  }

  // Build Monday–Sunday 7-day strip for Daily Limit widget
  final weekStart = today.subtract(Duration(days: today.weekday - 1));
  final weekCells = <String>[];
  for (int i = 0; i < 7; i++) {
    final d = weekStart.add(Duration(days: i));
    final s = statusForDate(d);
    final star = d == today ? '*' : '';
    weekCells.add('${_kWeekDayLabels[i]}:$s$star');
  }

  // Build 4-month LeetCode-style heatmap ending with the current month
  final heatmapMonthLabels = <String>[];
  final heatmapStarts = <String>[];
  final heatmapMonths = <String>[];

  for (int offset = 3; offset >= 0; offset--) {
    final mDate = DateTime(now.year, now.month - offset, 1);
    final mDays = DateTime(mDate.year, mDate.month + 1, 0).day;
    heatmapMonthLabels.add(_kShortMonthNames[mDate.month - 1]);
    heatmapStarts.add('${mDate.weekday - 1}');
    final mCells = <String>[];
    for (int d = 1; d <= mDays; d++) {
      final cellDate = DateTime(mDate.year, mDate.month, d);
      final s = statusForDate(cellDate);
      final mapped = s == 'f' && cellDate.isBefore(today) ? 'p' : s;
      mCells.add('$mapped${cellDate == today ? '*' : ''}');
    }
    heatmapMonths.add(mCells.join(','));
  }

  final monthTitle = '${_kMonthNames[now.month - 1]} ${now.year}';
  final monthSummary =
      '$onTrack on track • $overDays over • $monthUsedPct% used';

  final normalizedTheme = (themeMode == 'light' || themeMode == 'dark' || themeMode == 'system')
      ? themeMode
      : 'dark';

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
    monthWarnDays: warnDays,
    monthDaysInMonth: daysInMonth,
    monthDaysTracked: trackedDays,
    monthDaysLeft: daysLeft,
    monthSummary: monthSummary,
    monthDaysCsv: cells.join(','),
    streakDays: streakDays,
    weekStatusCsv: weekCells.join(','),
    heatmapLabels: heatmapMonthLabels.join(','),
    heatmapStartWeekdays: heatmapStarts.join(','),
    heatmapCsv: heatmapMonths.join('|'),
    themeMode: normalizedTheme,
  );
}
