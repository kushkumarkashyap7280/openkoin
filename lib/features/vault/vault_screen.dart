import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:open_filex/open_filex.dart';
import '../../core/currency/currency_presets.dart';
import '../../core/theme/openkoin_theme.dart';
import '../../data/database/database_queries.dart';
import '../../data/providers/database_providers.dart';
import '../../shared/widgets/confirm_dialog.dart';
import '../../shared/widgets/glass_widgets.dart';
import '../transactions/transaction_detail_screen.dart';

/// Shows optional receipt photos/PDFs linked to real transactions.
/// Standalone unlinked bill uploads are intentionally excluded so exports stay clean.
class VaultScreen extends ConsumerWidget {
  const VaultScreen({super.key});

  Future<void> _deleteFileAndRecord(
    BuildContext context,
    WidgetRef ref,
    int id,
    String path,
    String fileName,
  ) async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Delete Receipt?',
      message: 'Remove "$fileName" from this phone?',
      confirmLabel: 'Delete',
    );
    if (!confirmed) return;

    final file = File(path);
    if (await file.exists()) {
      await file.delete();
    }
    await ref.read(appDatabaseProvider).deleteAttachment(id);
  }

  void _openAttachment(BuildContext context, String path, String mimeType) {
    final file = File(path);
    if (!file.existsSync()) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('File not found on this phone.')),
      );
      return;
    }
    if (mimeType == 'application/pdf') {
      OpenFilex.open(path);
      return;
    }
    Navigator.of(context, rootNavigator: true).push(
      MaterialPageRoute<void>(
        builder: (_) => Scaffold(
          backgroundColor: Colors.black,
          appBar: AppBar(
            backgroundColor: Colors.black,
            foregroundColor: Colors.white,
            title: const Text('Receipt Photo'),
          ),
          body: Center(
            child: InteractiveViewer(
              child: Image.file(file),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.koinTheme;
    final symbol = ref.watch(currencySymbolProvider);
    final allTx = ref.watch(allTransactionsProvider).valueOrNull ?? const [];
    final txById = {for (final tx in allTx) tx.id: tx};
    final files = (ref.watch(attachmentsProvider).valueOrNull ?? const [])
        .where((a) => a.ownerType == 'transaction' && txById.containsKey(a.ownerId))
        .toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 8, 18, 120),
      children: [
        GlassCard(
          borderRadius: 30,
          strong: true,
          padding: const EdgeInsets.all(22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Saved Receipts',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 6),
              Text(
                'Receipts are optional and always linked to an entry when you add it. This keeps your backups and Excel exports clean.',
                style: TextStyle(fontSize: 13, color: t.textMuted, height: 1.45),
              ),
              const SizedBox(height: 10),
              Text(
                '${files.length} linked ${files.length == 1 ? 'receipt' : 'receipts'} saved on phone',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: t.accent,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        if (files.isEmpty)
          GlassCard(
            borderRadius: 26,
            padding: const EdgeInsets.all(24),
            child: Text(
              'No receipts yet. When adding an entry, tap Camera, Gallery, or PDF if you want to save a receipt for it.',
              style: TextStyle(fontSize: 13, color: t.textMuted, height: 1.45),
              textAlign: TextAlign.center,
            ),
          ),
        for (final a in files) ...[
          Builder(
            builder: (context) {
              final tx = txById[a.ownerId]!;
              final isPdf = a.mimeType == 'application/pdf';
              final file = File(a.localPath);
              final hasThumb = !isPdf && file.existsSync();

              return GlassCard(
                borderRadius: 24,
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                onTap: () => _openAttachment(context, a.localPath, a.mimeType),
                child: Row(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(14),
                      child: SizedBox(
                        width: 48,
                        height: 48,
                        child: hasThumb
                            ? Image.file(file, fit: BoxFit.cover)
                            : Container(
                                color: t.glassStrong,
                                child: Icon(
                                  isPdf
                                      ? Icons.picture_as_pdf_rounded
                                      : Icons.receipt_long_rounded,
                                  size: 22,
                                  color: t.accent,
                                ),
                              ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            a.fileName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 2),
                          GestureDetector(
                            onTap: () =>
                                Navigator.of(context, rootNavigator: true).push(
                              MaterialPageRoute<void>(
                                builder: (_) =>
                                    TransactionDetailScreen(transaction: tx),
                              ),
                            ),
                            child: Text(
                              'Linked: ${formatMoney(tx.amount, symbol)} • ${tx.note.isNotEmpty ? tx.note : tx.paymentMode}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: t.accent,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: Icon(
                        Icons.delete_outline_rounded,
                        size: 20,
                        color: t.textMuted,
                      ),
                      onPressed: () => _deleteFileAndRecord(
                        context,
                        ref,
                        a.id,
                        a.localPath,
                        a.fileName,
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
          const SizedBox(height: 10),
        ],
      ],
    );
  }
}
