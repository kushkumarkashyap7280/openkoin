import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:archive/archive.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import '../../core/theme/openkoin_theme.dart';
import '../../data/database/database_queries.dart';
import '../../data/providers/database_providers.dart';
import '../../domain/backup_service.dart';
import '../../domain/excel_service.dart';
import '../../shared/widgets/confirm_dialog.dart';
import '../../shared/widgets/glass_widgets.dart';

class BackupScreen extends ConsumerStatefulWidget {
  const BackupScreen({super.key});

  @override
  ConsumerState<BackupScreen> createState() => _BackupScreenState();
}

class _BackupScreenState extends ConsumerState<BackupScreen> {
  String? _error;
  String? _statusMessage;
  File? _lastBackup;
  List<File> _savedBackups = const [];
  bool _working = false;
  double? _progress;
  String? _progressLabel;

  @override
  void initState() {
    super.initState();
    _loadExistingBackups();
  }

  Future<void> _loadExistingBackups() async {
    try {
      final docs = await getApplicationDocumentsDirectory();
      final files = docs
          .listSync()
          .whereType<File>()
          .where((f) {
            final name = p.basename(f.path);
            return name.startsWith('openkoin_backup_') &&
                name.endsWith('.zip');
          })
          .toList()
        ..sort((a, b) => b.lastModifiedSync().compareTo(a.lastModifiedSync()));
      if (!mounted) return;
      setState(() => _savedBackups = files);
    } catch (_) {
      // Ignore directory read errors on initial load.
    }
  }

  Future<void> _createZipBackup() async {
    setState(() {
      _working = true;
      _error = null;
      _statusMessage = null;
      _progress = 0.1;
      _progressLabel = 'Preparing workbook...';
    });
    try {
      final db = ref.read(appDatabaseProvider);
      final settings = await db.getSettings();
      final xlsx = exportFullWorkbook(
        settings: settings,
        categories: await db.getActiveCategories(),
        transactions: await db.getAllTransactions(),
        people: await db.getPeople(),
        ledgerEntries: await db.getAllLedgerEntries(),
      );

      final archive = Archive();
      archive.addFile(ArchiveFile('openkoin_data.xlsx', xlsx.length, xlsx));

      final manifest = utf8.encode(jsonEncode({
        'app': 'OpenKoin',
        'schemaVersion': db.schemaVersion,
        'createdAt': DateTime.now().toIso8601String(),
        'currency': settings.currencyCode,
      }));
      archive.addFile(ArchiveFile('manifest.json', manifest.length, manifest));

      final attachments = await db.watchAttachments().first;
      for (int i = 0; i < attachments.length; i++) {
        final a = attachments[i];
        if (mounted) {
          setState(() {
            _progress = 0.25 + 0.55 * ((i + 1) / attachments.length);
            _progressLabel =
                'Packing receipts (${i + 1}/${attachments.length})...';
          });
        }
        final f = File(a.localPath);
        if (await f.exists()) {
          final bytes = await f.readAsBytes();
          archive.addFile(
              ArchiveFile('vault/${a.fileName}', bytes.length, bytes));
        }
      }

      if (mounted) {
        setState(() {
          _progress = 0.9;
          _progressLabel = 'Compressing .zip archive...';
        });
      }
      final zipBytes = ZipEncoder().encode(archive);
      if (zipBytes == null) {
        throw StateError('Could not encode backup archive.');
      }
      final docs = await getApplicationDocumentsDirectory();
      final outPath = p.join(
        docs.path,
        'openkoin_backup_${DateTime.now().millisecondsSinceEpoch}.zip',
      );
      final file = await File(outPath).writeAsBytes(zipBytes, flush: true);

      if (!mounted) return;
      setState(() => _lastBackup = file);
      await _loadExistingBackups();
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = 'Could not create backup: $e');
    } finally {
      if (mounted) {
        setState(() {
          _working = false;
          _progress = null;
          _progressLabel = null;
        });
      }
    }
  }

  Future<void> _restoreZipBackup() async {
    setState(() {
      _error = null;
      _statusMessage = null;
    });
    try {
      final picked = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['zip'],
      );
      if (picked == null || picked.files.single.path == null) return;

      final zipBytes = await File(picked.files.single.path!).readAsBytes();
      final db = ref.read(appDatabaseProvider);
      final inspection = inspectBackupZip(
        zipBytes,
        currentSchemaVersion: db.schemaVersion,
      );
      if (!inspection.isCompatible) {
        if (!mounted) return;
        setState(() => _error = inspection.errorMessage ?? 'Invalid backup.');
        return;
      }

      final existing = await db.getAllTransactions();
      final report = validateAndParseWorkbook(
        Uint8List.fromList(inspection.xlsxBytes!),
        existingTransactions: existing,
      );
      final schemaLabel = inspection.manifest != null
          ? 'Schema v${inspection.manifest!.schemaVersion}'
          : 'Legacy backup';

      if (!mounted) return;
      final confirmed = await showConfirmDialog(
        context,
        title: 'Restore Backup?',
        message:
            '$schemaLabel • ${report.validExpenses.length} entries & ${inspection.vaultFiles.length} receipts found. New entries will be merged without deleting existing data.',
        confirmLabel: 'Merge & Restore',
      );
      if (!confirmed) return;

      setState(() {
        _working = true;
        _progress = 0.05;
        _progressLabel = 'Restoring entries...';
      });
      final cats = await db.getActiveCategories();
      final catByName = {for (final c in cats) c.name.toLowerCase(): c.id};

      final rows = report.validExpenses;
      final totalSteps = rows.length + inspection.vaultFiles.length;
      int done = 0;

      for (final row in rows) {
        await db.addTransaction(
          type: row.type,
          amount: row.amount,
          currencyCode: row.currencyCode,
          categoryId: catByName[row.categoryName.toLowerCase()],
          paymentMode: row.paymentMode,
          date: row.date,
          note: row.note,
        );
        done++;
        if (mounted && totalSteps > 0 && (done % 5 == 0 || done == rows.length)) {
          setState(() {
            _progress = done / totalSteps;
            _progressLabel = 'Restoring entries ($done/${rows.length})...';
          });
        }
      }

      if (inspection.vaultFiles.isNotEmpty) {
        final docs = await getApplicationDocumentsDirectory();
        final vaultDir = Directory(p.join(docs.path, 'receipt_vault'));
        if (!await vaultDir.exists()) {
          await vaultDir.create(recursive: true);
        }
        int rDone = 0;
        for (final entry in inspection.vaultFiles.entries) {
          final target = File(p.join(vaultDir.path, entry.key));
          if (!await target.exists()) {
            await target.writeAsBytes(entry.value, flush: true);
          }
          rDone++;
          done++;
          if (mounted && totalSteps > 0) {
            setState(() {
              _progress = done / totalSteps;
              _progressLabel =
                  'Restoring receipts ($rDone/${inspection.vaultFiles.length})...';
            });
          }
        }
      }

      if (!mounted) return;
      setState(() {
        _statusMessage =
            'Restored ${report.validExpenses.length} entries and ${inspection.vaultFiles.length} receipt files ($schemaLabel).';
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = 'Could not restore backup: $e');
    } finally {
      if (mounted) {
        setState(() {
          _working = false;
          _progress = null;
          _progressLabel = null;
        });
      }
    }
  }

  Future<void> _deleteBackup(File file) async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Delete Backup?',
      message: 'Remove "${p.basename(file.path)}" from this phone?',
      confirmLabel: 'Delete',
    );
    if (!confirmed) return;
    if (await file.exists()) await file.delete();
    if (_lastBackup?.path == file.path) {
      setState(() => _lastBackup = null);
    }
    await _loadExistingBackups();
  }

  String _formatSize(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  @override
  Widget build(BuildContext context) {
    final t = context.koinTheme;
    final txCount = ref.watch(allTransactionsProvider).valueOrNull?.length ?? 0;
    final peopleCount = ref.watch(peopleProvider).valueOrNull?.length ?? 0;
    final receiptsCount =
        ref.watch(attachmentsProvider).valueOrNull?.length ?? 0;

    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 8, 18, 120),
      children: [
        Container(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            color: t.pastelMint,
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
                      Icons.archive_rounded,
                      color: t.onInk,
                      size: 21,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Backup (.zip)',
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
                'Saves all entries and receipts in one file.',
                style: TextStyle(
                  fontSize: 13,
                  color: t.onHero.withValues(alpha: 0.8),
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _CountChip('$txCount ${txCount == 1 ? 'entry' : 'entries'}'),
                  _CountChip(
                      '$peopleCount ${peopleCount == 1 ? 'person' : 'people'}'),
                  _CountChip(
                      '$receiptsCount ${receiptsCount == 1 ? 'receipt' : 'receipts'}'),
                ],
              ),
              if (_working) ...[
                const SizedBox(height: 14),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      _progressLabel ?? 'Working...',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: t.onHero,
                      ),
                    ),
                    if (_progress != null)
                      Text(
                        '${(_progress! * 100).round()}%',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: t.onHero,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 6),
                ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: LinearProgressIndicator(
                    value: _progress,
                    minHeight: 7,
                    backgroundColor: Colors.white.withValues(alpha: 0.55),
                    color: t.inkStrong,
                  ),
                ),
              ],
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: t.inkStrong,
                    foregroundColor: t.onInk,
                    minimumSize: const Size(0, 50),
                    shape: const StadiumBorder(),
                  ),
                  onPressed: _working ? null : _createZipBackup,
                  icon: Icon(
                    _working
                        ? Icons.hourglass_top_rounded
                        : Icons.download_done_rounded,
                    size: 18,
                  ),
                  label: Text(
                    _working ? 'Working...' : 'Create Backup (.zip)',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: t.inkStrong,
                    side: BorderSide(color: t.inkStrong.withValues(alpha: 0.35)),
                    minimumSize: const Size(0, 48),
                    shape: const StadiumBorder(),
                  ),
                  onPressed: _working ? null : _restoreZipBackup,
                  icon: const Icon(Icons.restore_rounded, size: 18),
                  label: const Text(
                    'Restore Backup (.zip)',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ],
          ),
        ),
        if (_statusMessage != null) ...[
          const SizedBox(height: 12),
          GlassCard(
            borderRadius: 22,
            child: Row(
              children: [
                Icon(Icons.check_circle_rounded, color: t.positive, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    _statusMessage!,
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
        if (_error != null) ...[
          const SizedBox(height: 12),
          GlassCard(
            borderRadius: 22,
            child: Text(
              _error!,
              style: TextStyle(fontSize: 12.5, color: t.negative),
            ),
          ),
        ],
        if (_lastBackup != null) ...[
          const SizedBox(height: 12),
          GlassCard(
            borderRadius: 24,
            strong: true,
            child: Row(
              children: [
                Icon(Icons.check_circle_rounded, color: t.positive, size: 22),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Backup saved on phone',
                        style: TextStyle(
                            fontSize: 13.5, fontWeight: FontWeight.w800),
                      ),
                      Text(
                        '${p.basename(_lastBackup!.path)} • ${_formatSize(_lastBackup!.lengthSync())}',
                        style: TextStyle(fontSize: 11.5, color: t.textMuted),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                TextButton(
                  onPressed: () => OpenFilex.open(_lastBackup!.path),
                  child: const Text('Open'),
                ),
              ],
            ),
          ),
        ],
        if (_savedBackups.isNotEmpty) ...[
          const SizedBox(height: 20),
          const Text(
            'Saved Backups',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 10),
          for (final file in _savedBackups) ...[
            GlassCard(
              borderRadius: 22,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Row(
                children: [
                  Icon(Icons.folder_zip_rounded, color: t.textMuted, size: 22),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          p.basename(file.path),
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                        Text(
                          _formatSize(file.lengthSync()),
                          style: TextStyle(fontSize: 11.5, color: t.textMuted),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Open backup',
                    onPressed: () => OpenFilex.open(file.path),
                    icon: const Icon(Icons.open_in_new_rounded, size: 19),
                  ),
                  IconButton(
                    tooltip: 'Delete backup',
                    onPressed: () => _deleteBackup(file),
                    icon: Icon(Icons.delete_outline_rounded,
                        size: 19, color: t.negative),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
          ],
        ],
      ],
    );
  }
}

class _CountChip extends StatelessWidget {
  const _CountChip(this.label);
  final String label;

  @override
  Widget build(BuildContext context) {
    final t = context.koinTheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.72),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: t.onHero,
        ),
      ),
    );
  }
}
