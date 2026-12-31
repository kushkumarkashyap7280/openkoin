import 'dart:typed_data';
import 'package:excel/excel.dart';
import '../data/database/app_database.dart';

/// Strict Excel (`.xlsx`) schema constants used for both export and import validation.
class ExcelSchema {
  static const sheetSummary = 'Summary';
  static const sheetExpenses = 'Expenses';
  static const sheetBudgets = 'Budgets';
  static const sheetPeople = 'People_Ledger';

  static const expenseHeaders = [
    'ID',
    'Date',
    'Type',
    'Category',
    'Amount',
    'Currency',
    'PaymentMode',
    'Note',
  ];

  static const budgetHeaders = [
    'Category',
    'AllocationType',
    'AllocationValue',
    'Rollover',
  ];

  static const peopleHeaders = [
    'ID',
    'Date',
    'PersonName',
    'Phone',
    'Type',
    'Amount',
    'Currency',
    'Note',
  ];
}

class ParsedExpenseRow {
  const ParsedExpenseRow({
    required this.date,
    required this.type,
    required this.categoryName,
    required this.amount,
    required this.currencyCode,
    required this.paymentMode,
    required this.note,
  });

  final DateTime date;
  final String type;
  final String categoryName;
  final double amount;
  final String currencyCode;
  final String paymentMode;
  final String note;
}

class ExcelImportReport {
  const ExcelImportReport({
    required this.validExpenses,
    required this.errors,
    required this.duplicateCount,
  });

  final List<ParsedExpenseRow> validExpenses;
  final List<String> errors;
  final int duplicateCount;

  bool get hasErrors => errors.isNotEmpty;
}

/// Generates a clean blank `.xlsx` template matching OpenKoin's strict schema.
Uint8List buildBlankTemplateWorkbook({String currencyCode = 'INR'}) {
  final excel = Excel.createExcel();
  final defaultSheet = excel.getDefaultSheet();
  if (defaultSheet != null) {
    excel.rename(defaultSheet, ExcelSchema.sheetSummary);
  }

  final summary = excel[ExcelSchema.sheetSummary];
  summary.appendRow([TextCellValue('Metric'), TextCellValue('Value')]);
  summary.appendRow([TextCellValue('Currency'), TextCellValue(currencyCode)]);
  summary.appendRow([TextCellValue('MonthlyTarget'), DoubleCellValue(25000)]);

  final exp = excel[ExcelSchema.sheetExpenses];
  exp.appendRow(ExcelSchema.expenseHeaders.map(TextCellValue.new).toList());
  exp.appendRow([
    IntCellValue(1),
    TextCellValue('2026-12-01'),
    TextCellValue('expense'),
    TextCellValue('Daily Food'),
    DoubleCellValue(180),
    TextCellValue(currencyCode),
    TextCellValue('UPI'),
    TextCellValue('Sample lunch entry'),
  ]);

  final budgets = excel[ExcelSchema.sheetBudgets];
  budgets.appendRow(ExcelSchema.budgetHeaders.map(TextCellValue.new).toList());
  budgets.appendRow([
    TextCellValue('Daily Food'),
    TextCellValue('fixed'),
    DoubleCellValue(6000),
    TextCellValue('false'),
  ]);

  final people = excel[ExcelSchema.sheetPeople];
  people.appendRow(ExcelSchema.peopleHeaders.map(TextCellValue.new).toList());

  return Uint8List.fromList(excel.encode()!);
}

/// Exports full OpenKoin data into a strict multi-sheet `.xlsx` workbook.
Uint8List exportFullWorkbook({
  required AppSetting settings,
  required List<Category> categories,
  required List<Transaction> transactions,
  required List<PeopleData> people,
  required List<LedgerEntry> ledgerEntries,
}) {
  final excel = Excel.createExcel();
  final defaultSheet = excel.getDefaultSheet();
  if (defaultSheet != null) {
    excel.rename(defaultSheet, ExcelSchema.sheetSummary);
  }

  final catNameById = {for (final c in categories) c.id: c.name};
  final personById = {for (final p in people) p.id: p};
  final totalSpent = transactions
      .where((t) => t.type != 'income')
      .fold<double>(0, (s, t) => s + t.amount);

  final summary = excel[ExcelSchema.sheetSummary];
  summary.appendRow([TextCellValue('Metric'), TextCellValue('Value')]);
  summary.appendRow(
      [TextCellValue('Currency'), TextCellValue(settings.currencyCode)]);
  summary.appendRow([
    TextCellValue('MonthlyTarget'),
    DoubleCellValue(settings.monthlyTarget),
  ]);
  summary.appendRow([TextCellValue('TotalSpent'), DoubleCellValue(totalSpent)]);
  summary.appendRow([
    TextCellValue('Remaining'),
    DoubleCellValue(settings.monthlyTarget - totalSpent),
  ]);

  final exp = excel[ExcelSchema.sheetExpenses];
  exp.appendRow(ExcelSchema.expenseHeaders.map(TextCellValue.new).toList());
  for (final tx in transactions) {
    final isoDate =
        '${tx.date.year.toString().padLeft(4, '0')}-${tx.date.month.toString().padLeft(2, '0')}-${tx.date.day.toString().padLeft(2, '0')}';
    exp.appendRow([
      IntCellValue(tx.id),
      TextCellValue(isoDate),
      TextCellValue(tx.type),
      TextCellValue(catNameById[tx.categoryId] ?? ''),
      DoubleCellValue(tx.amount),
      TextCellValue(tx.currencyCode),
      TextCellValue(tx.paymentMode),
      TextCellValue(tx.note),
    ]);
  }

  final budgets = excel[ExcelSchema.sheetBudgets];
  budgets.appendRow(ExcelSchema.budgetHeaders.map(TextCellValue.new).toList());
  for (final c in categories) {
    budgets.appendRow([
      TextCellValue(c.name),
      TextCellValue(c.allocationType),
      DoubleCellValue(c.allocationValue),
      TextCellValue(c.rollover.toString()),
    ]);
  }

  final ppl = excel[ExcelSchema.sheetPeople];
  ppl.appendRow(ExcelSchema.peopleHeaders.map(TextCellValue.new).toList());
  for (final e in ledgerEntries) {
    final person = personById[e.personId];
    final d = e.createdAt;
    final isoDate =
        '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
    ppl.appendRow([
      IntCellValue(e.id),
      TextCellValue(isoDate),
      TextCellValue(person?.name ?? ''),
      TextCellValue(person?.phone ?? ''),
      TextCellValue(e.type),
      DoubleCellValue(e.amount),
      TextCellValue(e.currencyCode),
      TextCellValue(e.note),
    ]);
  }

  return Uint8List.fromList(excel.encode()!);
}

/// Validates and parses an `.xlsx` workbook against the strict `Expenses` schema.
ExcelImportReport validateAndParseWorkbook(
  Uint8List bytes, {
  required List<Transaction> existingTransactions,
}) {
  final excel = Excel.decodeBytes(bytes);
  final errors = <String>[];
  final parsed = <ParsedExpenseRow>[];
  var duplicates = 0;

  final sheet = excel.tables[ExcelSchema.sheetExpenses];
  if (sheet == null || sheet.rows.isEmpty) {
    return const ExcelImportReport(
      validExpenses: [],
      errors: ['Missing required "Expenses" sheet.'],
      duplicateCount: 0,
    );
  }

  final headers = sheet.rows.first
      .map((cell) => cell?.value?.toString().trim() ?? '')
      .toList();
  for (var i = 0; i < ExcelSchema.expenseHeaders.length; i++) {
    final expected = ExcelSchema.expenseHeaders[i];
    if (i >= headers.length || headers[i] != expected) {
      errors.add(
        'Header mismatch at column ${i + 1}: expected "$expected", found "${i < headers.length ? headers[i] : ''}".',
      );
    }
  }
  if (errors.isNotEmpty) {
    return ExcelImportReport(
      validExpenses: const [],
      errors: errors,
      duplicateCount: 0,
    );
  }

  final existingKeys = existingTransactions
      .map((t) =>
          '${t.date.year}-${t.date.month}-${t.date.day}|${t.type}|${t.amount.toStringAsFixed(2)}|${t.note}')
      .toSet();

  for (var r = 1; r < sheet.rows.length; r++) {
    final row = sheet.rows[r];
    String val(int col) =>
        col < row.length ? (row[col]?.value?.toString().trim() ?? '') : '';

    final dateRaw = val(1);
    final typeRaw = val(2).toLowerCase();
    final catName = val(3);
    final amountRaw = val(4);
    final curr = val(5).isEmpty ? 'INR' : val(5).toUpperCase();
    final mode = val(6).isEmpty ? 'UPI' : val(6);
    final note = val(7);

    if (dateRaw.isEmpty && amountRaw.isEmpty && note.isEmpty) continue;

    final date = DateTime.tryParse(dateRaw);
    if (date == null) {
      errors.add('Row ${r + 1}: invalid Date "$dateRaw" (use YYYY-MM-DD).');
      continue;
    }
    if (!{'expense', 'income', 'split'}.contains(typeRaw)) {
      errors.add(
          'Row ${r + 1}: invalid Type "$typeRaw" (use expense/income/split).');
      continue;
    }
    final amount = double.tryParse(amountRaw.replaceAll(',', ''));
    if (amount == null || amount <= 0) {
      errors.add('Row ${r + 1}: invalid Amount "$amountRaw".');
      continue;
    }

    final key =
        '${date.year}-${date.month}-${date.day}|$typeRaw|${amount.toStringAsFixed(2)}|$note';
    if (existingKeys.contains(key)) {
      duplicates++;
    }

    parsed.add(
      ParsedExpenseRow(
        date: date,
        type: typeRaw,
        categoryName: catName,
        amount: amount,
        currencyCode: curr,
        paymentMode: mode,
        note: note,
      ),
    );
  }

  return ExcelImportReport(
    validExpenses: parsed,
    errors: errors,
    duplicateCount: duplicates,
  );
}
