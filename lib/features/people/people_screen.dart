import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/currency/currency_presets.dart';
import '../../core/theme/openkoin_theme.dart';
import '../../data/providers/database_providers.dart';
import '../../domain/ledger_calculator.dart';
import '../../shared/widgets/glass_widgets.dart';
import 'people_sheets.dart';
import 'person_card.dart';
import 'person_detail_screen.dart';

class PeopleScreen extends ConsumerWidget {
  const PeopleScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.koinTheme;
    final symbol = ref.watch(currencySymbolProvider);
    final people = ref.watch(peopleProvider).valueOrNull ?? const [];
    final entries = ref.watch(allLedgerEntriesProvider).valueOrNull ?? const [];
    final summary = calculateLedgerSummary(people: people, entries: entries);
    final cardColors = [
      t.pastelLilac,
      t.pastelOrange,
      t.pastelMint,
      t.pastelBlue,
    ];

    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 6, 18, 130),
      children: [
        Container(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            color: t.pastelBlue,
            borderRadius: BorderRadius.circular(30),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'People Balance',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: t.onHero.withValues(alpha: 0.78),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      formatMoney(summary.overallNet, symbol),
                      style: TextStyle(
                        fontSize: 30,
                        fontWeight: FontWeight.w900,
                        color: t.onHero,
                      ),
                    ),
                    Text(
                      'Get ${formatMoney(summary.totalToReceive, symbol)} • Owe ${formatMoney(summary.totalToPay, symbol)}',
                      style: TextStyle(
                        fontSize: 12,
                        color: t.onHero.withValues(alpha: 0.8),
                      ),
                    ),
                  ],
                ),
              ),
              GestureDetector(
                onTap: () => showAddPersonSheet(context, ref),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 11,
                  ),
                  decoration: BoxDecoration(
                    color: t.inkStrong,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.person_add_rounded, size: 17, color: t.onInk),
                      const SizedBox(width: 6),
                      Text(
                        'Add',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: t.onInk,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        if (summary.peopleBalances.isEmpty)
          GlassCard(
            borderRadius: 26,
            padding: const EdgeInsets.all(24),
            child: Text(
              'No contacts added yet. Tap Add to pick from phone contacts or type a name.',
              style: TextStyle(fontSize: 13, color: t.textMuted),
              textAlign: TextAlign.center,
            ),
          ),
        for (var i = 0; i < summary.peopleBalances.length; i++) ...[
          PersonCard(
            pb: summary.peopleBalances[i],
            symbol: symbol,
            cardTint: cardColors[i % cardColors.length],
            onAddEntry: () {
              final pb = summary.peopleBalances[i];
              final tint = cardColors[i % cardColors.length];
              Navigator.of(context, rootNavigator: true).push(
                MaterialPageRoute<void>(
                  builder: (_) => PersonDetailScreen(
                    person: pb.person,
                    cardTint: tint,
                  ),
                ),
              );
            },
            onSettle: () => showLedgerEntrySheet(
              context,
              ref,
              summary.peopleBalances[i],
              initialType: 'settlement',
            ),
            onCopyReminder: () {
              final pb = summary.peopleBalances[i];
              final amt = formatMoney(pb.netBalance.abs(), symbol);
              final msg = pb.netBalance >= 0
                  ? 'Hi ${pb.person.name}, friendly reminder about $amt pending.'
                  : 'Hi ${pb.person.name}, I owe you $amt.';
              Clipboard.setData(ClipboardData(text: msg));
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Reminder copied — paste in WhatsApp/SMS'),
                ),
              );
            },
          ),
          const SizedBox(height: 12),
        ],
      ],
    );
  }
}
