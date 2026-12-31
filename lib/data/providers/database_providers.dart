import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../domain/budget_period.dart';
import '../database/app_database.dart';
import '../database/database_queries.dart';

/// Holds and persists the active budget period (Monthly, Weekly, or Custom + auto-repeat).
class BudgetPeriodNotifier extends Notifier<BudgetPeriodConfig> {
  bool _hydrated = false;

  @override
  BudgetPeriodConfig build() {
    final settings = ref.watch(settingsStreamProvider).valueOrNull;
    if (settings != null) {
      _hydrated = true;
      return BudgetPeriodConfig(
        mode: BudgetPeriodMode.values.firstWhere(
          (m) => m.name == settings.budgetPeriodMode,
          orElse: () => BudgetPeriodMode.monthly,
        ),
        customStart: settings.budgetCustomStart,
        customEnd: settings.budgetCustomEnd,
        autoRepeat: settings.budgetAutoRepeat,
      );
    }
    return _hydrated ? state : const BudgetPeriodConfig();
  }

  Future<void> _persist(BudgetPeriodConfig next) async {
    state = next;
    await ref.read(appDatabaseProvider).updateBudgetPeriod(
          mode: next.mode.name,
          customStart: next.customStart,
          customEnd: next.customEnd,
          autoRepeat: next.autoRepeat,
        );
  }

  void setConfig(BudgetPeriodConfig config) => _persist(config);
  void setMode(BudgetPeriodMode mode) => _persist(state.copyWith(mode: mode));
  void setCustomRange(DateTime start, DateTime end) {
    _persist(
      state.copyWith(
        mode: BudgetPeriodMode.custom,
        customStart: start,
        customEnd: end,
      ),
    );
  }

  void setAutoRepeat(bool value) =>
      _persist(state.copyWith(autoRepeat: value));
}

final budgetPeriodProvider =
    NotifierProvider<BudgetPeriodNotifier, BudgetPeriodConfig>(
  BudgetPeriodNotifier.new,
);

/// Active resolved date window derived from [budgetPeriodProvider] and
/// the user's [trackingStartDate] (clamps first partial month/week cleanly).
final activeBudgetRangeProvider = Provider<ActiveBudgetRange>((ref) {
  final period = ref.watch(budgetPeriodProvider);
  final startDate =
      ref.watch(settingsStreamProvider).valueOrNull?.trackingStartDate;
  return resolveBudgetRange(period, trackingStartDate: startDate);
});

/// Singleton Drift database provider. Override with `AppDatabase(NativeDatabase.memory())` in tests.
final appDatabaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase();
  ref.onDispose(db.close);
  return db;
});

/// Live stream of the singleton AppSettings row.
final settingsStreamProvider = StreamProvider<AppSetting>((ref) {
  return ref.watch(appDatabaseProvider).watchSettings();
});

/// Active display currency symbol (defaults to ₹ before DB finishes loading).
final currencySymbolProvider = Provider<String>((ref) {
  return ref.watch(settingsStreamProvider).valueOrNull?.currencySymbol ?? '₹';
});

/// Active display currency code (defaults to INR before DB finishes loading).
final currencyCodeProvider = Provider<String>((ref) {
  return ref.watch(settingsStreamProvider).valueOrNull?.currencyCode ?? 'INR';
});

/// Active (non-archived) budget categories.
final activeCategoriesProvider = StreamProvider<List<Category>>((ref) {
  return ref.watch(appDatabaseProvider).watchActiveCategories();
});

/// Currently selected month key for dashboard/budgets/stats.
class SelectedMonthNotifier extends Notifier<DateTime> {
  @override
  DateTime build() {
    final now = DateTime.now();
    return DateTime(now.year, now.month, 1);
  }

  void setMonth(DateTime month) => state = DateTime(month.year, month.month, 1);
}

final selectedMonthProvider =
    NotifierProvider<SelectedMonthNotifier, DateTime>(SelectedMonthNotifier.new);

/// Live stream of transactions in the selected month.
final currentMonthTransactionsProvider = StreamProvider<List<Transaction>>((ref) {
  final month = ref.watch(selectedMonthProvider);
  return ref
      .watch(appDatabaseProvider)
      .watchMonthTransactions(month.year, month.month);
});

/// Live stream of all transactions.
final allTransactionsProvider = StreamProvider<List<Transaction>>((ref) {
  return ref.watch(appDatabaseProvider).watchAllTransactions();
});

/// Transactions falling inside the active budget period (Monthly / Weekly / Custom).
final periodTransactionsProvider = Provider<List<Transaction>>((ref) {
  final all = ref.watch(allTransactionsProvider).valueOrNull ?? const [];
  final range = ref.watch(activeBudgetRangeProvider);
  return all.where((tx) => range.contains(tx.date)).toList();
});

/// Live stream of recurring monthly bills.
final recurringBillsProvider = StreamProvider<List<RecurringBill>>((ref) {
  return ref.watch(appDatabaseProvider).watchRecurringBills();
});

/// Live stream of people in the ledger.
final peopleProvider = StreamProvider<List<PeopleData>>((ref) {
  return ref.watch(appDatabaseProvider).watchPeople();
});

/// Live stream of all ledger entries.
final allLedgerEntriesProvider = StreamProvider<List<LedgerEntry>>((ref) {
  return ref.watch(appDatabaseProvider).watchAllLedgerEntries();
});

/// Live stream of stored attachments.
final attachmentsProvider = StreamProvider<List<Attachment>>((ref) {
  return ref.watch(appDatabaseProvider).watchAttachments();
});

/// Live stream of savings goals.
final savingsGoalsProvider = StreamProvider<List<SavingsGoal>>((ref) {
  return ref.watch(appDatabaseProvider).watchSavingsGoals();
});
