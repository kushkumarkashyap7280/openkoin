import '../data/database/app_database.dart';

/// A frequently repeated expense derived offline from transaction history
/// so users can log common daily items in one tap.
class FrequentExpenseTemplate {
  const FrequentExpenseTemplate({
    required this.label,
    required this.amount,
    required this.paymentMode,
    required this.note,
    required this.count,
    required this.lastUsed,
    this.categoryId,
  });

  final String label;
  final double amount;
  final int? categoryId;
  final String paymentMode;
  final String note;
  final int count;
  final DateTime lastUsed;
}

/// Groups past expense transactions and returns up to [limit] frequent
/// templates sorted by repeat count (desc) then most recent use (desc).
///
/// Only expenses with `count >= 2` are returned (or if fewer than 2 exist,
/// returns the most recent distinct expenses up to [limit] only when
/// [includeSingleUse] is true — default `false` so new users stay clean).
List<FrequentExpenseTemplate> computeFrequentTemplates(
  List<Transaction> transactions, {
  Map<int, Category> categoriesById = const {},
  int limit = 5,
  bool includeSingleUse = false,
}) {
  final buckets = <String, _TemplateBucket>{};

  for (final tx in transactions) {
    if (tx.type != 'expense' || tx.amount <= 0) continue;
    final cleanNote = tx.note.trim();
    final normalizedNote = cleanNote.toLowerCase();
    final roundedAmount = (tx.amount * 100).round();
    final key =
        '${tx.categoryId ?? -1}|${tx.paymentMode}|$roundedAmount|$normalizedNote';

    final existing = buckets[key];
    if (existing == null) {
      final fallbackLabel =
          cleanNote.isNotEmpty ? cleanNote : (categoriesById[tx.categoryId]?.name ?? 'Expense');
      buckets[key] = _TemplateBucket(
        label: fallbackLabel,
        amount: tx.amount,
        categoryId: tx.categoryId,
        paymentMode: tx.paymentMode,
        note: cleanNote,
        count: 1,
        lastUsed: tx.date,
      );
    } else {
      existing.count += 1;
      if (tx.date.isAfter(existing.lastUsed)) {
        existing.lastUsed = tx.date;
      }
    }
  }

  final filtered = buckets.values
      .where((b) => includeSingleUse || b.count >= 2)
      .toList()
    ..sort((a, b) {
      final cmpCount = b.count.compareTo(a.count);
      if (cmpCount != 0) return cmpCount;
      return b.lastUsed.compareTo(a.lastUsed);
    });

  return filtered
      .take(limit)
      .map(
        (b) => FrequentExpenseTemplate(
          label: b.label,
          amount: b.amount,
          categoryId: b.categoryId,
          paymentMode: b.paymentMode,
          note: b.note,
          count: b.count,
          lastUsed: b.lastUsed,
        ),
      )
      .toList();
}

/// Counts consecutive days ending today where total expense <= [dailyLimit].
///
/// Returns `0` when [dailyLimit] is non-positive or the user has no expense
/// history yet (never shows a fake streak on an empty database).
int computeUnderBudgetStreak({
  required List<Transaction> transactions,
  required double dailyLimit,
  required DateTime now,
  int maxLookbackDays = 60,
}) {
  if (dailyLimit <= 0 || transactions.isEmpty) return 0;

  final today = DateTime(now.year, now.month, now.day);
  DateTime? earliestExpenseDay;
  final spendByDay = <DateTime, double>{};

  for (final tx in transactions) {
    if (tx.type == 'income') continue;
    final day = DateTime(tx.date.year, tx.date.month, tx.date.day);
    if (day.isAfter(today)) continue;
    spendByDay[day] = (spendByDay[day] ?? 0) + tx.amount;
    if (earliestExpenseDay == null || day.isBefore(earliestExpenseDay)) {
      earliestExpenseDay = day;
    }
  }

  if (earliestExpenseDay == null) return 0;

  int streak = 0;
  for (int offset = 0; offset < maxLookbackDays; offset++) {
    final day = today.subtract(Duration(days: offset));
    if (day.isBefore(earliestExpenseDay)) break;
    final spent = spendByDay[day] ?? 0;
    if (spent <= dailyLimit) {
      streak += 1;
    } else {
      break;
    }
  }
  return streak;
}

class _TemplateBucket {
  _TemplateBucket({
    required this.label,
    required this.amount,
    required this.categoryId,
    required this.paymentMode,
    required this.note,
    required this.count,
    required this.lastUsed,
  });

  final String label;
  final double amount;
  final int? categoryId;
  final String paymentMode;
  final String note;
  int count;
  DateTime lastUsed;
}
