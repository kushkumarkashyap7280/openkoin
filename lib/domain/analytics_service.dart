import '../data/database/app_database.dart';

class CategorySlice {
  const CategorySlice({
    required this.name,
    required this.amount,
    required this.share,
    this.colorHex,
  });

  final String name;
  final double amount;
  final double share; // 0..1
  final String? colorHex;
}

class AnalyticsSnapshot {
  const AnalyticsSnapshot({
    required this.totalExpense,
    required this.totalIncome,
    required this.categorySlices,
    required this.paymentModeSplit,
    required this.paymentModeAmounts,
    required this.weeklySpend,
    this.previousExpense,
    this.elapsedDays = 0,
  });

  final double totalExpense;
  final double totalIncome;
  final List<CategorySlice> categorySlices;
  final Map<String, double> paymentModeSplit; // mode -> share (0..1)
  final Map<String, double> paymentModeAmounts; // mode -> absolute amount
  final List<double> weeklySpend; // 4 buckets: W1..W4
  final double? previousExpense;
  final int elapsedDays;

  double get netSaved => totalIncome - totalExpense;
  double get dailyAverage =>
      elapsedDays <= 0 ? 0 : totalExpense / elapsedDays;
  double? get expenseDelta =>
      previousExpense == null ? null : totalExpense - previousExpense!;
}

AnalyticsSnapshot buildAnalyticsSnapshot({
  required List<Category> categories,
  required List<Transaction> transactions,
  List<Transaction> previousTransactions = const [],
  bool hasPreviousPeriod = false,
  int elapsedDays = 0,
}) {
  final catById = {for (final c in categories) c.id: c};
  final byCatAmount = <String, double>{};
  final byCatColor = <String, String?>{};
  final byMode = <String, double>{};
  final weekly = [0.0, 0.0, 0.0, 0.0];
  double totalExpense = 0;
  double totalIncome = 0;

  for (final tx in transactions) {
    if (tx.type == 'income') {
      totalIncome += tx.amount;
      continue;
    }
    totalExpense += tx.amount;
    final cat = catById[tx.categoryId];
    final name = cat?.name ?? 'Uncategorized';
    byCatAmount[name] = (byCatAmount[name] ?? 0) + tx.amount;
    byCatColor.putIfAbsent(name, () => cat?.colorHex);
    byMode[tx.paymentMode] = (byMode[tx.paymentMode] ?? 0) + tx.amount;

    final weekIndex = ((tx.date.day - 1) ~/ 7).clamp(0, 3);
    weekly[weekIndex] += tx.amount;
  }

  double? prevExpense;
  if (hasPreviousPeriod) {
    prevExpense = 0;
    for (final tx in previousTransactions) {
      if (tx.type != 'income') {
        prevExpense = prevExpense! + tx.amount;
      }
    }
  }

  final slices = byCatAmount.entries
      .map((e) => CategorySlice(
            name: e.key,
            amount: e.value,
            share: totalExpense <= 0 ? 0 : e.value / totalExpense,
            colorHex: byCatColor[e.key],
          ))
      .toList()
    ..sort((a, b) => b.amount.compareTo(a.amount));

  final sortedModes = byMode.entries.toList()
    ..sort((a, b) => b.value.compareTo(a.value));

  final modeSplit = <String, double>{
    for (final e in sortedModes)
      e.key: totalExpense <= 0 ? 0 : e.value / totalExpense,
  };
  final modeAmounts = <String, double>{
    for (final e in sortedModes) e.key: e.value,
  };

  return AnalyticsSnapshot(
    totalExpense: totalExpense,
    totalIncome: totalIncome,
    categorySlices: slices,
    paymentModeSplit: modeSplit,
    paymentModeAmounts: modeAmounts,
    weeklySpend: weekly,
    previousExpense: prevExpense,
    elapsedDays: elapsedDays,
  );
}
