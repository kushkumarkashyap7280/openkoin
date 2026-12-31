import 'dart:convert';
import 'dart:io';
import 'package:archive/archive.dart';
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

class BackupScreen extends ConsumerStatefulWidget {
  const BackupScreen({super.key});

  @override
  ConsumerState<BackupScreen> createState() => _BackupScreenState();
}

class _BackupScreenState extends ConsumerState<BackupScreen> {
  String? _error;
  File? _lastBackup;
  List<File> _savedBackups = const [];
  bool _working = false;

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
      for (final a in attachments) {
        final f = File(a.localPath);
        if (await f.exists()) {
          final bytes = await f.readAsBytes();
          archive.addFile(
              ArchiveFile('vault/${a.fileName}', bytes.length, bytes));
        }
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
      if (mounted) setState(() => _working = false);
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
                  const Expanded(
                    child: Text(
                      'Offline Backup (.zip)',
                      style:
                          TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                'Saves your Excel workbook, manifest, and linked receipt files into one offline archive right on your phone.',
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
                    _working ? 'Creating backup...' : 'Create Backup (.zip)',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ],
          ),
        ),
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
