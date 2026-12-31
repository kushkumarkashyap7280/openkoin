import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import '../../core/theme/openkoin_theme.dart';
import '../../data/database/database_queries.dart';
import '../../data/providers/database_providers.dart';
import '../../domain/excel_service.dart';
import '../../shared/widgets/confirm_dialog.dart';
import '../../shared/widgets/glass_widgets.dart';

class ExcelScreen extends ConsumerStatefulWidget {
  const ExcelScreen({super.key});

  @override
  ConsumerState<ExcelScreen> createState() => _ExcelScreenState();
}

class _ExcelScreenState extends ConsumerState<ExcelScreen> {
  ExcelImportReport? _report;
  File? _lastExported;
  String? _statusMessage;
  bool _isError = false;
  bool _working = false;

  String _formatSize(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  Future<void> _exportWorkbook({required bool blankTemplate}) async {
    setState(() {
      _working = true;
      _isError = false;
      _statusMessage = null;
    });
    try {
      final db = ref.read(appDatabaseProvider);
      final settings = await db.getSettings();
      final bytes = blankTemplate
          ? buildBlankTemplateWorkbook(currencyCode: settings.currencyCode)
          : exportFullWorkbook(
              settings: settings,
              categories: await db.getActiveCategories(),
              transactions: await db.getAllTransactions(),
              people: await db.getPeople(),
              ledgerEntries: await db.getAllLedgerEntries(),
            );

      final docs = await getApplicationDocumentsDirectory();
      final fileName = blankTemplate
          ? 'openkoin_template.xlsx'
          : 'openkoin_export_${DateTime.now().millisecondsSinceEpoch}.xlsx';
      final file = File(p.join(docs.path, fileName));
      await file.writeAsBytes(bytes, flush: true);

      if (!mounted) return;
      setState(() {
        _lastExported = file;
        _statusMessage =
            'Saved $fileName (${_formatSize(file.lengthSync())}).';
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isError = true;
        _statusMessage = 'Could not export Excel file: $e';
      });
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  Future<void> _pickAndValidateImport() async {
    setState(() {
      _isError = false;
      _statusMessage = null;
    });
    try {
      final res = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['xlsx'],
      );
      if (res == null || res.files.single.path == null) return;
      final bytes = await File(res.files.single.path!).readAsBytes();
      final existing = await ref.read(appDatabaseProvider).getAllTransactions();
      final report = validateAndParseWorkbook(
        bytes,
        existingTransactions: existing,
      );
      if (!mounted) return;
      setState(() {
        _report = report;
        _lastExported = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isError = true;
        _statusMessage = 'Could not read Excel file: $e';
      });
    }
  }

  Future<void> _commitImport({required bool replace}) async {
    final report = _report;
    if (report == null || report.validExpenses.isEmpty) return;

    if (replace) {
      final confirmed = await showConfirmDialog(
        context,
        title: 'Replace All Entries?',
        message:
            'This deletes your existing entries and replaces them with ${report.validExpenses.length} imported rows.',
        confirmLabel: 'Replace All',
      );
      if (!confirmed) return;
    }

    setState(() {
      _working = true;
      _isError = false;
    });
    try {
      final db = ref.read(appDatabaseProvider);
      if (replace) {
        await db.delete(db.transactions).go();
      }
      final cats = await db.getActiveCategories();
      final catByName = {for (final c in cats) c.name.toLowerCase(): c.id};

      for (final row in report.validExpenses) {
        await db.addTransaction(
          type: row.type,
          amount: row.amount,
          currencyCode: row.currencyCode,
          categoryId: catByName[row.categoryName.toLowerCase()],
          paymentMode: row.paymentMode,
          date: row.date,
          note: row.note,
        );
      }

      if (!mounted) return;
      setState(() {
        _statusMessage =
            'Imported ${report.validExpenses.length} entries (${replace ? 'Replace' : 'Merge'}).';
        _report = null;
        _lastExported = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isError = true;
        _statusMessage = 'Import failed: $e';
      });
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.koinTheme;
    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 8, 18, 120),
      children: [
        Container(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            color: t.pastelBlue,
            borderRadius: BorderRadius.circular(30),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: t.inkStrong,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(
                      Icons.table_chart_rounded,
                      color: t.onInk,
                      size: 21,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Excel Sync (.xlsx)',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: t.onHero,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                'Export or import .xlsx files.',
                style: TextStyle(
                  fontSize: 12.5,
                  color: t.onHero.withValues(alpha: 0.8),
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: t.inkStrong,
                    foregroundColor: t.onInk,
                    minimumSize: const Size(0, 50),
                    shape: const StadiumBorder(),
                  ),
                  onPressed: _working
                      ? null
                      : () => _exportWorkbook(blankTemplate: false),
                  icon: const Icon(Icons.download_rounded, size: 18),
                  label: const Text(
                    'Export Full Workbook (.xlsx)',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        backgroundColor: Colors.white.withValues(alpha: 0.72),
                        foregroundColor: t.onHero,
                        side: BorderSide.none,
                        minimumSize: const Size(0, 44),
                        shape: const StadiumBorder(),
                      ),
                      onPressed: _working
                          ? null
                          : () => _exportWorkbook(blankTemplate: true),
                      child: const Text(
                        'Blank Template',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        backgroundColor: Colors.white.withValues(alpha: 0.72),
                        foregroundColor: t.onHero,
                        side: BorderSide.none,
                        minimumSize: const Size(0, 44),
                        shape: const StadiumBorder(),
                      ),
                      onPressed: _working ? null : _pickAndValidateImport,
                      icon: const Icon(Icons.upload_file_rounded, size: 16),
                      label: const Text(
                        'Import .xlsx',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        if (_statusMessage != null) ...[
          const SizedBox(height: 12),
          GlassCard(
            borderRadius: 22,
            strong: true,
            child: Row(
              children: [
                Icon(
                  _isError ? Icons.error_outline_rounded : Icons.check_circle_rounded,
                  color: _isError ? t.negative : t.positive,
                  size: 20,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    _statusMessage!,
                    style: TextStyle(
                      fontSize: 12.5,
                      color: _isError ? t.negative : t.textPrimary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                if (_lastExported != null && !_isError)
                  TextButton(
                    onPressed: () => OpenFilex.open(_lastExported!.path),
                    child: const Text('Open'),
                  ),
              ],
            ),
          ),
        ],
        if (_report != null) ...[
          const SizedBox(height: 12),
          GlassCard(
            borderRadius: 26,
            strong: true,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Import Preview',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 6),
                Text(
                  'Valid: ${_report!.validExpenses.length}  •  Duplicates: ${_report!.duplicateCount}  •  Errors: ${_report!.errors.length}',
                  style: TextStyle(
                    fontSize: 12,
                    color: t.textMuted,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                for (final err in _report!.errors.take(6))
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      '• $err',
                      style: TextStyle(fontSize: 11.5, color: t.negative),
                    ),
                  ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          shape: const StadiumBorder(),
                          minimumSize: const Size(0, 46),
                        ),
                        onPressed: _working || _report!.validExpenses.isEmpty
                            ? null
                            : () => _commitImport(replace: false),
                        child: const Text(
                          'Merge',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: FilledButton(
                        style: FilledButton.styleFrom(
                          backgroundColor: t.negative,
                          foregroundColor: Colors.white,
                          minimumSize: const Size(0, 46),
                          shape: const StadiumBorder(),
                        ),
                        onPressed: _working || _report!.validExpenses.isEmpty
                            ? null
                            : () => _commitImport(replace: true),
                        child: const Text(
                          'Replace All',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}
