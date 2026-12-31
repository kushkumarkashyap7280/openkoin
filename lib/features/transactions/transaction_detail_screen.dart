import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:open_filex/open_filex.dart';
import '../../core/currency/currency_presets.dart';
import '../../core/theme/openkoin_theme.dart';
import '../../data/database/app_database.dart';
import '../../data/database/database_queries.dart';
import '../../data/providers/database_providers.dart';
import '../../shared/widgets/confirm_dialog.dart';
import '../budgets/category_icons.dart';
import 'quick_add_sheet.dart';

String _formatFriendlyDate(DateTime date) {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final d = DateTime(date.year, date.month, date.day);
  final diff = today.difference(d).inDays;
  if (diff == 0) return 'Today';
  if (diff == 1) return 'Yesterday';
  const days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  const months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];
  return '${days[d.weekday - 1]}, ${d.day} ${months[d.month - 1]} ${d.year}';
}

/// Clean detail screen opened when tapping any entry.
class TransactionDetailScreen extends ConsumerWidget {
  const TransactionDetailScreen({super.key, required this.transaction});

  final Transaction transaction;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.koinTheme;
    final symbol = ref.watch(currencySymbolProvider);
    final allTx = ref.watch(allTransactionsProvider).valueOrNull ?? const [];
    final tx =
        allTx.where((x) => x.id == transaction.id).firstOrNull ?? transaction;
    final categories =
        ref.watch(activeCategoriesProvider).valueOrNull ?? const [];
    final category = categories.where((c) => c.id == tx.categoryId).firstOrNull;
    final attachments = (ref.watch(attachmentsProvider).valueOrNull ?? const [])
        .where((a) => a.ownerType == 'transaction' && a.ownerId == tx.id)
        .toList();

    final isIncome = tx.type == 'income';
    final cardTint = isIncome ? t.pastelMint : t.pastelOrange;
    final amountColor = isIncome ? t.positive : t.negative;

    return Scaffold(
      backgroundColor: t.sheetBackground,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 12, 18, 12),
              child: Row(
                children: [
                  GestureDetector(
                    onTap: () => Navigator.of(context).pop(),
                    child: Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: t.glassStrong,
                        border: Border.all(color: t.glassBorder),
                      ),
                      child: Icon(
                        Icons.arrow_back_rounded,
                        size: 22,
                        color: t.textPrimary,
                      ),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      'Entry Details',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w800,
                        color: t.textPrimary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 44),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(18, 6, 18, 24),
                children: [
                  Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: cardTint,
                      borderRadius: BorderRadius.circular(30),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            if (!isIncome && category != null)
                              CategoryBadge(
                                name: category.name,
                                colorHex: category.colorHex,
                                size: 46,
                                fallbackColor: t.inkStrong,
                              )
                            else
                              Container(
                                width: 46,
                                height: 46,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: t.inkStrong,
                                ),
                                child: Icon(
                                  isIncome
                                      ? Icons.south_west_rounded
                                      : Icons.north_east_rounded,
                                  color: t.onInk,
                                  size: 22,
                                ),
                              ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: t.isDark
                                    ? const Color(0xD90B0E14)
                                    : Colors.white.withValues(alpha: 0.72),
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                isIncome ? 'Got Money' : 'Spent',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w800,
                                  color: amountColor,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        Text(
                          '${isIncome ? '+' : '-'}${formatMoney(tx.amount, symbol)}',
                          style: TextStyle(
                            fontSize: 36,
                            fontWeight: FontWeight.w900,
                            letterSpacing: -1,
                            color: t.onHero,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          tx.note.isNotEmpty
                              ? tx.note
                              : (category?.name ??
                                  (isIncome ? 'Got Money' : 'Spent')),
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: t.onHero.withValues(alpha: 0.8),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: t.glassStrong,
                      borderRadius: BorderRadius.circular(26),
                      border: Border.all(color: t.glassBorder),
                    ),
                    child: Column(
                      children: [
                        _DetailRow(
                          'Category',
                          category?.name ?? (isIncome ? 'Income' : 'General'),
                        ),
                        const Divider(height: 22),
                        _DetailRow('Paid With', tx.paymentMode),
                        const Divider(height: 22),
                        _DetailRow('Date', _formatFriendlyDate(tx.date)),
                      ],
                    ),
                  ),
                  if (attachments.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    Text(
                      'Receipts',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: t.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    for (final a in attachments) ...[
                      GestureDetector(
                        onTap: () {
                          if (File(a.localPath).existsSync()) {
                            OpenFilex.open(a.localPath);
                          }
                        },
                        child: Container(
                          padding: const EdgeInsets.all(14),
                          margin: const EdgeInsets.only(bottom: 8),
                          decoration: BoxDecoration(
                            color: t.glassStrong,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: t.glassBorder),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                a.mimeType == 'application/pdf'
                                    ? Icons.picture_as_pdf_rounded
                                    : Icons.image_rounded,
                                color: t.accent,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  a.fileName,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w600,
                                    color: t.textPrimary,
                                  ),
                                ),
                              ),
                              Icon(
                                Icons.open_in_new_rounded,
                                size: 18,
                                color: t.textMuted,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ],
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.fromLTRB(18, 10, 18, 16),
              decoration: BoxDecoration(
                color: t.sheetBackground,
                border: Border(
                  top: BorderSide(color: t.glassBorder),
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: t.negative,
                        side:
                            BorderSide(color: t.negative.withValues(alpha: 0.4)),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: const StadiumBorder(),
                      ),
                      onPressed: () async {
                        final confirmed = await showConfirmDialog(
                          context,
                          title: 'Delete Entry?',
                          message: 'Delete ${formatMoney(tx.amount, symbol)}?',
                        );
                        if (!confirmed) return;
                        final db = ref.read(appDatabaseProvider);
                        await db.deleteTransaction(tx.id);
                        if (!context.mounted) return;
                        Navigator.of(context).pop();
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: const Text('Entry deleted'),
                            action: SnackBarAction(
                              label: 'Undo',
                              onPressed: () => db.restoreTransaction(tx),
                            ),
                          ),
                        );
                      },
                      icon: const Icon(Icons.delete_outline_rounded, size: 18),
                      label: const Text('Delete'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: t.inkStrong,
                        foregroundColor: t.onInk,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: const StadiumBorder(),
                      ),
                      onPressed: () => showQuickAddSheet(context, existing: tx),
                      icon: const Icon(Icons.edit_outlined, size: 18),
                      label: const Text('Edit'),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 13.5,
            color: Color(0xFF5F6675),
          ),
        ),
        Text(
          value,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: Color(0xFF0F1115),
          ),
        ),
      ],
    );
  }
}
