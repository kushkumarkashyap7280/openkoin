import 'package:drift/drift.dart';
import 'app_database.dart';

/// Clean CRUD extensions across all OpenKoin tables (keeps `app_database.dart` lean).
extension OpenKoinQueries on AppDatabase {
  // --- Categories / Buckets ---
  Stream<List<Category>> watchActiveCategories() {
    return (select(categories)
          ..where((c) => c.isArchived.equals(false))
          ..orderBy([(c) => OrderingTerm.asc(c.sortOrder), (c) => OrderingTerm.asc(c.id)]))
        .watch();
  }

  Future<List<Category>> getActiveCategories() {
    return (select(categories)
          ..where((c) => c.isArchived.equals(false))
          ..orderBy([(c) => OrderingTerm.asc(c.sortOrder), (c) => OrderingTerm.asc(c.id)]))
        .get();
  }

  Future<int> addCategory({
    required String name,
    String iconKey = 'wallet',
    String colorHex = '#38BDF8',
    String allocationType = 'fixed',
    double allocationValue = 0,
    bool rollover = false,
  }) {
    return into(categories).insert(
      CategoriesCompanion.insert(
        name: name.trim(),
        iconKey: Value(iconKey),
        colorHex: Value(colorHex),
        allocationType: Value(allocationType),
        allocationValue: Value(allocationValue),
        rollover: Value(rollover),
      ),
    );
  }

  Future<void> updateCategory({
    required int id,
    required String name,
    required String allocationType,
    required double allocationValue,
    required bool rollover,
    String? iconKey,
  }) async {
    await (update(categories)..where((c) => c.id.equals(id))).write(
      CategoriesCompanion(
        name: Value(name.trim()),
        allocationType: Value(allocationType),
        allocationValue: Value(allocationValue),
        rollover: Value(rollover),
        iconKey: iconKey != null ? Value(iconKey) : const Value.absent(),
      ),
    );
  }

  Future<void> archiveCategory(int id) async {
    await (update(categories)..where((c) => c.id.equals(id)))
        .write(const CategoriesCompanion(isArchived: Value(true)));
  }

  // --- Transactions ---
  Stream<List<Transaction>> watchMonthTransactions(int year, int month) {
    final start = DateTime(year, month, 1);
    final end = DateTime(year, month + 1, 1);
    return (select(transactions)
          ..where((t) =>
              t.date.isBiggerOrEqualValue(start) &
              t.date.isSmallerThanValue(end))
          ..orderBy([(t) => OrderingTerm.desc(t.date), (t) => OrderingTerm.desc(t.id)]))
        .watch();
  }

  Stream<List<Transaction>> watchAllTransactions() {
    return (select(transactions)
          ..orderBy([(t) => OrderingTerm.desc(t.date), (t) => OrderingTerm.desc(t.id)]))
        .watch();
  }

  Future<List<Transaction>> getAllTransactions() {
    return (select(transactions)
          ..orderBy([(t) => OrderingTerm.desc(t.date), (t) => OrderingTerm.desc(t.id)]))
        .get();
  }

  Future<int> addTransaction({
    required String type,
    required double amount,
    required String currencyCode,
    int? categoryId,
    String paymentMode = 'UPI',
    DateTime? date,
    String note = '',
    int? recurringId,
  }) {
    return into(transactions).insert(
      TransactionsCompanion.insert(
        type: type,
        amount: amount,
        currencyCode: Value(currencyCode),
        categoryId: Value(categoryId),
        paymentMode: Value(paymentMode),
        date: date ?? DateTime.now(),
        note: Value(note.trim()),
        recurringId: Value(recurringId),
      ),
    );
  }

  Future<void> deleteTransaction(int id) async {
    await (delete(transactions)..where((t) => t.id.equals(id))).go();
  }

  Future<void> restoreTransaction(Transaction tx) async {
    await into(transactions).insert(
      TransactionsCompanion.insert(
        id: Value(tx.id),
        type: tx.type,
        amount: tx.amount,
        currencyCode: Value(tx.currencyCode),
        categoryId: Value(tx.categoryId),
        paymentMode: Value(tx.paymentMode),
        date: tx.date,
        note: Value(tx.note),
        recurringId: Value(tx.recurringId),
        createdAt: Value(tx.createdAt),
      ),
      mode: InsertMode.insertOrReplace,
    );
  }

  // --- Recurring Bills ---
  Stream<List<RecurringBill>> watchRecurringBills() {
    return (select(recurringBills)
          ..where((b) => b.isActive.equals(true))
          ..orderBy([(b) => OrderingTerm.asc(b.dueDay)]))
        .watch();
  }

  Future<int> addRecurringBill({
    required String title,
    required double amount,
    int? categoryId,
    String paymentMode = 'UPI',
    int dueDay = 1,
  }) {
    return into(recurringBills).insert(
      RecurringBillsCompanion.insert(
        title: title.trim(),
        amount: amount,
        categoryId: Value(categoryId),
        paymentMode: Value(paymentMode),
        dueDay: Value(dueDay.clamp(1, 28)),
      ),
    );
  }

  Future<int> markRecurringBillPaid({
    required RecurringBill bill,
    required String monthKey,
    required String currencyCode,
  }) async {
    return transaction(() async {
      await (update(recurringBills)..where((b) => b.id.equals(bill.id))).write(
        RecurringBillsCompanion(lastPaidMonth: Value(monthKey)),
      );
      return addTransaction(
        type: 'expense',
        amount: bill.amount,
        currencyCode: currencyCode,
        categoryId: bill.categoryId,
        paymentMode: bill.paymentMode,
        date: DateTime.now(),
        note: '${bill.title} (Bill)',
        recurringId: bill.id,
      );
    });
  }

  Future<void> undoMarkRecurringBillPaid({
    required int billId,
    required String? previousPaidMonth,
    required int createdTransactionId,
  }) async {
    await transaction(() async {
      await (update(recurringBills)..where((b) => b.id.equals(billId))).write(
        RecurringBillsCompanion(lastPaidMonth: Value(previousPaidMonth)),
      );
      await deleteTransaction(createdTransactionId);
    });
  }

  Future<void> deleteRecurringBill(int id) async {
    await (delete(recurringBills)..where((b) => b.id.equals(id))).go();
  }

  // --- People Ledger ---
  Stream<List<PeopleData>> watchPeople() {
    return (select(people)..orderBy([(p) => OrderingTerm.asc(p.name)])).watch();
  }

  Future<List<PeopleData>> getPeople() {
    return (select(people)..orderBy([(p) => OrderingTerm.asc(p.name)])).get();
  }

  Future<int> addPerson({
    required String name,
    String phone = '',
    bool fromContacts = false,
  }) {
    return into(people).insert(
      PeopleCompanion.insert(
        name: name.trim(),
        phone: Value(phone.trim()),
        fromContacts: Value(fromContacts),
      ),
    );
  }

  Stream<List<LedgerEntry>> watchAllLedgerEntries() {
    return (select(ledgerEntries)
          ..orderBy([(e) => OrderingTerm.desc(e.createdAt), (e) => OrderingTerm.desc(e.id)]))
        .watch();
  }

  Future<List<LedgerEntry>> getAllLedgerEntries() {
    return (select(ledgerEntries)
          ..orderBy([(e) => OrderingTerm.desc(e.createdAt), (e) => OrderingTerm.desc(e.id)]))
        .get();
  }

  Future<int> addLedgerEntry({
    required int personId,
    required String type,
    required double amount,
    required String currencyCode,
    DateTime? dueDate,
    String note = '',
  }) {
    return into(ledgerEntries).insert(
      LedgerEntriesCompanion.insert(
        personId: personId,
        type: type,
        amount: amount,
        currencyCode: Value(currencyCode),
        dueDate: Value(dueDate),
        note: Value(note.trim()),
      ),
    );
  }

  Future<void> deleteLedgerEntry(int id) async {
    await (delete(ledgerEntries)..where((e) => e.id.equals(id))).go();
  }

  // --- Attachments ---
  Stream<List<Attachment>> watchAttachments() {
    return (select(attachments)
          ..orderBy([(a) => OrderingTerm.desc(a.createdAt)]))
        .watch();
  }

  Future<int> addAttachment({
    required String ownerType,
    required int ownerId,
    required String localPath,
    required String fileName,
    String mimeType = 'image/jpeg',
    int sizeBytes = 0,
    DateTime? warrantyExpiry,
  }) {
    return into(attachments).insert(
      AttachmentsCompanion.insert(
        ownerType: ownerType,
        ownerId: ownerId,
        localPath: localPath,
        fileName: fileName,
        mimeType: Value(mimeType),
        sizeBytes: Value(sizeBytes),
        warrantyExpiry: Value(warrantyExpiry),
      ),
    );
  }

  Future<void> deleteAttachment(int id) async {
    await (delete(attachments)..where((a) => a.id.equals(id))).go();
  }

  // --- Savings Goals ---
  Stream<List<SavingsGoal>> watchSavingsGoals() {
    return (select(savingsGoals)
          ..orderBy([(g) => OrderingTerm.desc(g.createdAt)]))
        .watch();
  }

  Future<int> addSavingsGoal({
    required String title,
    required double targetAmount,
    double savedAmount = 0,
    DateTime? targetDate,
  }) {
    return into(savingsGoals).insert(
      SavingsGoalsCompanion.insert(
        title: title.trim(),
        targetAmount: targetAmount,
        savedAmount: Value(savedAmount),
        targetDate: Value(targetDate),
      ),
    );
  }

  Future<void> addGoalContribution({
    required SavingsGoal goal,
    required double delta,
  }) async {
    final next = (goal.savedAmount + delta).clamp(0.0, double.infinity);
    await (update(savingsGoals)..where((g) => g.id.equals(goal.id))).write(
      SavingsGoalsCompanion(savedAmount: Value(next)),
    );
  }

  Future<void> deleteSavingsGoal(int id) async {
    await (delete(savingsGoals)..where((g) => g.id.equals(id))).go();
  }
}
