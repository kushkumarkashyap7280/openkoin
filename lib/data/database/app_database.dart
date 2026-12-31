import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

part 'app_database.g.dart';

/// Singleton app preferences row (`id = 1`).
class AppSettings extends Table {
  IntColumn get id => integer().withDefault(const Constant(1))();
  TextColumn get currencySymbol => text().withDefault(const Constant('₹'))();
  TextColumn get currencyCode => text().withDefault(const Constant('INR'))();
  RealColumn get monthlyTarget => real().withDefault(const Constant(25000))();
  IntColumn get monthStartDay => integer().withDefault(const Constant(1))();
  TextColumn get themePalette =>
      text().withDefault(const Constant('midnightAurora'))();
  BoolColumn get onboardingCompleted =>
      boolean().withDefault(const Constant(false))();
  BoolColumn get appLockEnabled =>
      boolean().withDefault(const Constant(false))();
  TextColumn get appLockPasswordHash => text().nullable()();
  BoolColumn get appLockBiometricEnabled =>
      boolean().withDefault(const Constant(false))();
  IntColumn get appLockTimeoutSeconds =>
      integer().withDefault(const Constant(0))();
  TextColumn get budgetPeriodMode =>
      text().withDefault(const Constant('monthly'))();
  DateTimeColumn get budgetCustomStart => dateTime().nullable()();
  DateTimeColumn get budgetCustomEnd => dateTime().nullable()();
  BoolColumn get budgetAutoRepeat =>
      boolean().withDefault(const Constant(true))();
  DateTimeColumn get trackingStartDate => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

/// Budget categories / smart buckets.
class Categories extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text().withLength(min: 1, max: 60)();
  TextColumn get iconKey => text().withDefault(const Constant('wallet'))();
  TextColumn get colorHex => text().withDefault(const Constant('#38BDF8'))();
  TextColumn get allocationType =>
      text().withDefault(const Constant('fixed'))(); // 'fixed' | 'percent'
  RealColumn get allocationValue => real().withDefault(const Constant(0))();
  BoolColumn get rollover => boolean().withDefault(const Constant(false))();
  BoolColumn get isArchived => boolean().withDefault(const Constant(false))();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();
}

/// Daily expense, income, or split transactions.
class Transactions extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get type => text()(); // 'expense' | 'income' | 'split'
  RealColumn get amount => real()();
  TextColumn get currencyCode => text().withDefault(const Constant('INR'))();
  IntColumn get categoryId =>
      integer().nullable().references(Categories, #id)();
  TextColumn get paymentMode =>
      text().withDefault(const Constant('UPI'))(); // Cash | UPI | Card | Bank
  DateTimeColumn get date => dateTime()();
  TextColumn get note => text().withDefault(const Constant(''))();
  IntColumn get recurringId => integer().nullable()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

/// Contacts tracked in the People Ledger (lend / borrow).
class People extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text().withLength(min: 1, max: 80)();
  TextColumn get phone => text().withDefault(const Constant(''))();
  BoolColumn get fromContacts => boolean().withDefault(const Constant(false))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

/// Credit / debit / settlement entries linked to a person.
class LedgerEntries extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get personId => integer().references(People, #id)();
  TextColumn get type => text()(); // 'credit' | 'debit' | 'settlement'
  RealColumn get amount => real()();
  TextColumn get currencyCode => text().withDefault(const Constant('INR'))();
  DateTimeColumn get dueDate => dateTime().nullable()();
  TextColumn get note => text().withDefault(const Constant(''))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

/// Local receipts, screenshots, and PDF attachments stored in private storage.
class Attachments extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get ownerType => text()(); // 'transaction' | 'ledger'
  IntColumn get ownerId => integer()();
  TextColumn get localPath => text()();
  TextColumn get fileName => text()();
  TextColumn get mimeType => text().withDefault(const Constant('image/jpeg'))();
  IntColumn get sizeBytes => integer().withDefault(const Constant(0))();
  DateTimeColumn get warrantyExpiry => dateTime().nullable()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

/// Recurring monthly bills (mobile recharge, Wi-Fi, rent, subscriptions).
class RecurringBills extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get title => text().withLength(min: 1, max: 80)();
  RealColumn get amount => real()();
  IntColumn get categoryId =>
      integer().nullable().references(Categories, #id)();
  TextColumn get paymentMode => text().withDefault(const Constant('UPI'))();
  IntColumn get dueDay => integer().withDefault(const Constant(1))();
  BoolColumn get isActive => boolean().withDefault(const Constant(true))();
  TextColumn get lastPaidMonth => text().nullable()(); // e.g. '2026-12'
}

/// Standalone savings goals separate from daily expenses.
class SavingsGoals extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get title => text().withLength(min: 1, max: 80)();
  RealColumn get targetAmount => real()();
  RealColumn get savedAmount => real().withDefault(const Constant(0))();
  DateTimeColumn get targetDate => dateTime().nullable()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

@DriftDatabase(
  tables: [
    AppSettings,
    Categories,
    Transactions,
    People,
    LedgerEntries,
    Attachments,
    RecurringBills,
    SavingsGoals,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor])
      : super(executor ?? driftDatabase(name: 'openkoin_db'));

  @override
  int get schemaVersion => 4;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (m) async {
          await m.createAll();
          await _seedInitialData();
        },
        onUpgrade: (m, from, to) async {
          if (from < 2) {
            await m.addColumn(appSettings, appSettings.budgetPeriodMode);
            await m.addColumn(appSettings, appSettings.budgetCustomStart);
            await m.addColumn(appSettings, appSettings.budgetCustomEnd);
            await m.addColumn(appSettings, appSettings.budgetAutoRepeat);
          }
          if (from < 3) {
            await m.addColumn(appSettings, appSettings.appLockPasswordHash);
            await m.addColumn(appSettings, appSettings.appLockBiometricEnabled);
            await m.addColumn(appSettings, appSettings.appLockTimeoutSeconds);
          }
          if (from < 4) {
            await m.addColumn(appSettings, appSettings.trackingStartDate);
          }
        },
        beforeOpen: (details) async {
          await customStatement('PRAGMA foreign_keys = ON');
        },
      );

  Future<void> _seedInitialData() async {
    await into(appSettings).insert(
      const AppSettingsCompanion(id: Value(1)),
      mode: InsertMode.insertOrIgnore,
    );
  }

  // --- Settings helpers ---

  Stream<AppSetting> watchSettings() {
    return (select(appSettings)..where((t) => t.id.equals(1)))
        .watchSingle();
  }

  Future<AppSetting> getSettings() {
    return (select(appSettings)..where((t) => t.id.equals(1))).getSingle();
  }

  Future<void> updateCurrency({
    required String symbol,
    required String code,
  }) async {
    await (update(appSettings)..where((t) => t.id.equals(1))).write(
      AppSettingsCompanion(
        currencySymbol: Value(symbol.trim()),
        currencyCode: Value(code.trim().toUpperCase()),
      ),
    );
  }

  Future<void> updateThemePalette(String paletteName) async {
    await (update(appSettings)..where((t) => t.id.equals(1))).write(
      AppSettingsCompanion(themePalette: Value(paletteName)),
    );
  }

  Future<void> updateMonthlyTarget(double target) async {
    await (update(appSettings)..where((t) => t.id.equals(1))).write(
      AppSettingsCompanion(monthlyTarget: Value(target)),
    );
  }

  Future<void> updateBudgetPeriod({
    required String mode,
    DateTime? customStart,
    DateTime? customEnd,
    required bool autoRepeat,
  }) async {
    await (update(appSettings)..where((t) => t.id.equals(1))).write(
      AppSettingsCompanion(
        budgetPeriodMode: Value(mode),
        budgetCustomStart: Value(customStart),
        budgetCustomEnd: Value(customEnd),
        budgetAutoRepeat: Value(autoRepeat),
      ),
    );
  }

  Future<void> updateTrackingStartDate(DateTime? date) async {
    final normalized =
        date == null ? null : DateTime(date.year, date.month, date.day);
    await (update(appSettings)..where((t) => t.id.equals(1))).write(
      AppSettingsCompanion(trackingStartDate: Value(normalized)),
    );
  }

  Future<void> completeOnboarding({
    required String currencySymbol,
    required String currencyCode,
    required double monthlyTarget,
    required String themePalette,
    DateTime? trackingStartDate,
    String? budgetPeriodMode,
  }) async {
    final now = DateTime.now();
    final start = trackingStartDate == null
        ? DateTime(now.year, now.month, now.day)
        : DateTime(
            trackingStartDate.year,
            trackingStartDate.month,
            trackingStartDate.day,
          );
    await (update(appSettings)..where((t) => t.id.equals(1))).write(
      AppSettingsCompanion(
        currencySymbol: Value(currencySymbol.trim()),
        currencyCode: Value(currencyCode.trim().toUpperCase()),
        monthlyTarget: Value(monthlyTarget),
        themePalette: Value(themePalette),
        trackingStartDate: Value(start),
        budgetPeriodMode: budgetPeriodMode != null
            ? Value(budgetPeriodMode)
            : const Value.absent(),
        onboardingCompleted: const Value(true),
      ),
    );
  }

  Future<void> setAppLockPassword({
    required String passwordHash,
    bool enableLock = true,
  }) async {
    await (update(appSettings)..where((t) => t.id.equals(1))).write(
      AppSettingsCompanion(
        appLockPasswordHash: Value(passwordHash),
        appLockEnabled: Value(enableLock),
      ),
    );
  }

  Future<void> setAppLockBiometricEnabled(bool enabled) async {
    await (update(appSettings)..where((t) => t.id.equals(1))).write(
      AppSettingsCompanion(
        appLockBiometricEnabled: Value(enabled),
      ),
    );
  }

  Future<void> setAppLockTimeoutSeconds(int seconds) async {
    await (update(appSettings)..where((t) => t.id.equals(1))).write(
      AppSettingsCompanion(
        appLockTimeoutSeconds: Value(seconds),
      ),
    );
  }

  Future<void> disableAppLock() async {
    await (update(appSettings)..where((t) => t.id.equals(1))).write(
      const AppSettingsCompanion(
        appLockEnabled: Value(false),
        appLockPasswordHash: Value(null),
        appLockBiometricEnabled: Value(false),
      ),
    );
  }
}
