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
class VaultScreen extends ConsumerStatefulWidget {
  const VaultScreen({super.key});

  @override
  ConsumerState<VaultScreen> createState() => _VaultScreenState();
}

class _VaultScreenState extends ConsumerState<VaultScreen> {
  final _searchController = TextEditingController();
  String _searchQuery = '';
  String _typeFilter = 'All';
  String _dateFilter = 'All Time';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _deleteFileAndRecord(
    BuildContext context,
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
  Widget build(BuildContext context) {
    final t = context.koinTheme;
    final symbol = ref.watch(currencySymbolProvider);
    final allTx = ref.watch(allTransactionsProvider).valueOrNull ?? const [];
    final txById = {for (final tx in allTx) tx.id: tx};
    final allFiles = (ref.watch(attachmentsProvider).valueOrNull ?? const [])
        .where(
            (a) => a.ownerType == 'transaction' && txById.containsKey(a.ownerId))
        .toList();

    final now = DateTime.now();
    final q = _searchQuery.trim().toLowerCase();
    final files = allFiles.where((a) {
      final isPdf = a.mimeType == 'application/pdf';
      if (_typeFilter == 'Photos' && isPdf) return false;
      if (_typeFilter == 'PDFs' && !isPdf) return false;
      final tx = txById[a.ownerId]!;
      if (_dateFilter == 'This Month' &&
          (tx.date.year != now.year || tx.date.month != now.month)) {
        return false;
      }
      if (q.isEmpty) return true;
      return a.fileName.toLowerCase().contains(q) ||
          tx.note.toLowerCase().contains(q) ||
          tx.paymentMode.toLowerCase().contains(q);
    }).toList();

    final hasActiveFilters =
        _typeFilter != 'All' || _dateFilter != 'All Time' || q.isNotEmpty;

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
                '${allFiles.length} linked ${allFiles.length == 1 ? 'receipt' : 'receipts'} saved on phone',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: t.accent,
                ),
              ),
            ],
          ),
        ),
        if (allFiles.isNotEmpty) ...[
          const SizedBox(height: 12),
          Container(
            decoration: BoxDecoration(
              color: const Color(0xFFF0F1F5),
              borderRadius: BorderRadius.circular(999),
            ),
            child: TextField(
              controller: _searchController,
              onChanged: (v) => setState(() => _searchQuery = v),
              decoration: InputDecoration(
                hintText: 'Search filename, note, UPI...',
                hintStyle: TextStyle(color: t.textMuted, fontSize: 13.5),
                prefixIcon:
                    Icon(Icons.search_rounded, size: 19, color: t.textMuted),
                suffixIcon: _searchQuery.isEmpty
                    ? null
                    : IconButton(
                        icon: Icon(
                          Icons.close_rounded,
                          size: 18,
                          color: t.textMuted,
                        ),
                        onPressed: () => setState(() {
                          _searchController.clear();
                          _searchQuery = '';
                        }),
                      ),
                border: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final opt in const ['All', 'Photos', 'PDFs'])
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: _VaultFilterPill(
                      label: opt,
                      selected: _typeFilter == opt,
                      onTap: () => setState(() => _typeFilter = opt),
                    ),
                  ),
                const SizedBox(width: 4),
                for (final opt in const ['All Time', 'This Month'])
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: _VaultFilterPill(
                      label: opt,
                      selected: _dateFilter == opt,
                      onTap: () => setState(() => _dateFilter = opt),
                    ),
                  ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 14),
        if (allFiles.isEmpty)
          GlassCard(
            borderRadius: 26,
            padding: const EdgeInsets.all(24),
            child: Text(
              'No receipts yet. When adding an entry, tap Camera, Gallery, or PDF if you want to save a receipt for it.',
              style: TextStyle(fontSize: 13, color: t.textMuted, height: 1.45),
              textAlign: TextAlign.center,
            ),
          )
        else if (files.isEmpty)
          GlassCard(
            borderRadius: 26,
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                const Text(
                  'No matching receipts',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 8),
                if (hasActiveFilters)
                  OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      shape: const StadiumBorder(),
                      foregroundColor: t.textPrimary,
                    ),
                    onPressed: () => setState(() {
                      _searchController.clear();
                      _searchQuery = '';
                      _typeFilter = 'All';
                      _dateFilter = 'All Time';
                    }),
                    child: const Text('Clear Filters'),
                  ),
              ],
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

class _VaultFilterPill extends StatelessWidget {
  const _VaultFilterPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.koinTheme;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? t.inkStrong : Colors.white,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: selected
                ? t.inkStrong
                : const Color(0xFF0F172A).withValues(alpha: 0.10),
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: selected ? t.onInk : t.textPrimary,
          ),
        ),
      ),
    );
  }
}
