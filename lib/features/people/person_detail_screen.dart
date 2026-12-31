import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/currency/currency_presets.dart';
import '../../core/theme/openkoin_theme.dart';
import '../../data/database/app_database.dart';
import '../../data/database/database_queries.dart';
import '../../data/providers/database_providers.dart';
import '../../domain/ledger_calculator.dart';
import '../../shared/widgets/confirm_dialog.dart';
import '../../shared/widgets/glass_widgets.dart';
import 'people_sheets.dart';

String _formatEntryDate(DateTime d) {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final day = DateTime(d.year, d.month, d.day);
  final diff = today.difference(day).inDays;
  if (diff == 0) return 'Today';
  if (diff == 1) return 'Yesterday';
  return '${d.day}/${d.month}/${d.year}';
}

String _entryLabel(String type) {
  switch (type) {
    case 'credit':
      return 'I Gave';
    case 'debit':
      return 'I Took';
    default:
      return 'Settled';
  }
}

/// Full history screen for one person in People Ledger.
class PersonDetailScreen extends ConsumerWidget {
  const PersonDetailScreen({
    super.key,
    required this.person,
    required this.cardTint,
  });

  final PeopleData person;
  final Color cardTint;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.koinTheme;
    final symbol = ref.watch(currencySymbolProvider);
    final allEntries =
        ref.watch(allLedgerEntriesProvider).valueOrNull ?? const [];
    final summary = calculateLedgerSummary(
      people: [person],
      entries: allEntries,
    );
    final pb = summary.peopleBalances.first;
    final entries = [...pb.entries]
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

    final net = pb.netBalance;
    final netLabel = net > 0
        ? "You'll Get"
        : net < 0
            ? 'You Owe'
            : 'All Settled';

    return Scaffold(
      backgroundColor: const Color(0xFFFAFAFD),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 12, 18, 10),
              child: Row(
                children: [
                  GestureDetector(
                    onTap: () => Navigator.of(context).pop(),
                    child: Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white,
                        border: Border.all(
                          color: const Color(0xFF0F172A).withValues(alpha: 0.12),
                        ),
                      ),
                      child: const Icon(Icons.arrow_back_rounded, size: 22),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      person.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  GestureDetector(
                    onTap: () {
                      final amt = formatMoney(net.abs(), symbol);
                      final msg = net >= 0
                          ? 'Hi ${person.name}, friendly reminder about $amt pending.'
                          : 'Hi ${person.name}, I owe you $amt.';
                      Clipboard.setData(ClipboardData(text: msg));
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Reminder copied — paste in WhatsApp/SMS'),
                        ),
                      );
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: const Color(0xFF0F172A).withValues(alpha: 0.12),
                        ),
                      ),
                      child: const Text(
                        'Remind',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(18, 4, 18, 24),
                children: [
                  Container(
                    padding: const EdgeInsets.all(22),
                    decoration: BoxDecoration(
                      color: cardTint,
                      borderRadius: BorderRadius.circular(30),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          netLabel,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: t.onHero.withValues(alpha: 0.78),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          formatMoney(net.abs(), symbol),
                          style: TextStyle(
                            fontSize: 34,
                            fontWeight: FontWeight.w900,
                            letterSpacing: -0.8,
                            color: t.onHero,
                          ),
                        ),
                        if (person.phone.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text(
                            person.phone,
                            style: TextStyle(
                              fontSize: 12.5,
                              color: t.onHero.withValues(alpha: 0.75),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'History',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 10),
                  if (entries.isEmpty)
                    GlassCard(
                      borderRadius: 24,
                      padding: const EdgeInsets.all(22),
                      child: Text(
                        'No entries with ${person.name} yet. Tap I Gave or I Took below.',
                        style: TextStyle(fontSize: 13, color: t.textMuted),
                        textAlign: TextAlign.center,
                      ),
                    )
                  else
                    for (final entry in entries) ...[
                      Builder(
                        builder: (context) {
                          final color = entry.type == 'credit'
                              ? const Color(0xFF059669)
                              : entry.type == 'debit'
                                  ? const Color(0xFFE11D48)
                                  : t.accent;
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: GlassCard(
                              borderRadius: 22,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 13,
                              ),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          entry.note.isNotEmpty
                                              ? entry.note
                                              : _entryLabel(entry.type),
                                          style: const TextStyle(
                                            fontSize: 14.5,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          '${_entryLabel(entry.type)} • ${_formatEntryDate(entry.createdAt)}',
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: t.textMuted,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Text(
                                    formatMoney(entry.amount, symbol),
                                    style: TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w800,
                                      color: color,
                                    ),
                                  ),
                                  IconButton(
                                    icon: Icon(
                                      Icons.delete_outline_rounded,
                                      size: 18,
                                      color: t.textMuted,
                                    ),
                                    onPressed: () async {
                                      final ok = await showConfirmDialog(
                                        context,
                                        title: 'Delete this entry?',
                                        message:
                                            'Remove ${formatMoney(entry.amount, symbol)} from ${person.name}?',
                                      );
                                      if (ok) {
                                        await ref
                                            .read(appDatabaseProvider)
                                            .deleteLedgerEntry(entry.id);
                                      }
                                    },
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ],
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.fromLTRB(18, 10, 18, 16),
              decoration: BoxDecoration(
                color: Colors.white,
                border: Border(
                  top: BorderSide(
                    color: const Color(0xFF0F172A).withValues(alpha: 0.08),
                  ),
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFF059669),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: const StadiumBorder(),
                      ),
                      onPressed: () => showLedgerEntrySheet(
                        context,
                        ref,
                        pb,
                        initialType: 'credit',
                      ),
                      child: const Text(
                        'I Gave',
                        style: TextStyle(fontWeight: FontWeight.w800),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFFE11D48),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: const StadiumBorder(),
                      ),
                      onPressed: () => showLedgerEntrySheet(
                        context,
                        ref,
                        pb,
                        initialType: 'debit',
                      ),
                      child: const Text(
                        'I Took',
                        style: TextStyle(fontWeight: FontWeight.w800),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: t.inkStrong,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: const StadiumBorder(),
                      ),
                      onPressed: () => showLedgerEntrySheet(
                        context,
                        ref,
                        pb,
                        initialType: 'settlement',
                      ),
                      child: const Text(
                        'Settled',
                        style: TextStyle(fontWeight: FontWeight.w800),
                      ),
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
