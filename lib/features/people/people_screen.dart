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

class PeopleScreen extends ConsumerStatefulWidget {
  const PeopleScreen({super.key});

  @override
  ConsumerState<PeopleScreen> createState() => _PeopleScreenState();
}

class _PeopleScreenState extends ConsumerState<PeopleScreen> {
  final _searchController = TextEditingController();
  String _searchQuery = '';
  String _statusFilter = 'All';
  String _sortBy = 'Highest';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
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

    final q = _searchQuery.trim().toLowerCase();
    final filtered = summary.peopleBalances.where((pb) {
      if (_statusFilter == 'To Get' && pb.netBalance <= 0) return false;
      if (_statusFilter == 'To Pay' && pb.netBalance >= 0) return false;
      if (_statusFilter == 'Settled' && pb.netBalance != 0) return false;
      if (q.isEmpty) return true;
      return pb.person.name.toLowerCase().contains(q) ||
          pb.person.phone.toLowerCase().contains(q);
    }).toList();

    if (_sortBy == 'Name') {
      filtered.sort(
        (a, b) => a.person.name.toLowerCase().compareTo(
              b.person.name.toLowerCase(),
            ),
      );
    } else {
      filtered.sort(
        (a, b) => b.netBalance.abs().compareTo(a.netBalance.abs()),
      );
    }

    final hasActiveFilters = _statusFilter != 'All' || q.isNotEmpty;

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
                    Wrap(
                      spacing: 8,
                      children: [
                        GestureDetector(
                          onTap: () => setState(() => _statusFilter =
                              _statusFilter == 'To Get' ? 'All' : 'To Get'),
                          child: Text(
                            'Get ${formatMoney(summary.totalToReceive, symbol)}',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: t.onHero.withValues(alpha: 0.85),
                              decoration: _statusFilter == 'To Get'
                                  ? TextDecoration.underline
                                  : TextDecoration.none,
                            ),
                          ),
                        ),
                        Text(
                          '•',
                          style: TextStyle(
                            fontSize: 12,
                            color: t.onHero.withValues(alpha: 0.6),
                          ),
                        ),
                        GestureDetector(
                          onTap: () => setState(() => _statusFilter =
                              _statusFilter == 'To Pay' ? 'All' : 'To Pay'),
                          child: Text(
                            'Owe ${formatMoney(summary.totalToPay, symbol)}',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: t.onHero.withValues(alpha: 0.85),
                              decoration: _statusFilter == 'To Pay'
                                  ? TextDecoration.underline
                                  : TextDecoration.none,
                            ),
                          ),
                        ),
                      ],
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
        if (summary.peopleBalances.isNotEmpty) ...[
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
                hintText: 'Search name or phone...',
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
                for (final opt in const ['All', 'To Get', 'To Pay', 'Settled'])
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: _PeopleFilterPill(
                      label: opt,
                      selected: _statusFilter == opt,
                      onTap: () => setState(() => _statusFilter = opt),
                    ),
                  ),
                const SizedBox(width: 4),
                for (final opt in const ['Highest', 'Name'])
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: _PeopleFilterPill(
                      label: 'Sort: $opt',
                      selected: _sortBy == opt,
                      onTap: () => setState(() => _sortBy = opt),
                    ),
                  ),
              ],
            ),
          ),
        ],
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
          )
        else if (filtered.isEmpty)
          GlassCard(
            borderRadius: 26,
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                Text(
                  'No matching contacts',
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                  ),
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
                      _statusFilter = 'All';
                    }),
                    child: const Text('Clear Filters'),
                  ),
              ],
            ),
          ),
        for (var i = 0; i < filtered.length; i++) ...[
          PersonCard(
            pb: filtered[i],
            symbol: symbol,
            cardTint: cardColors[i % cardColors.length],
            onAddEntry: () {
              final pb = filtered[i];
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
              filtered[i],
              initialType: 'settlement',
            ),
            onCopyReminder: () {
              final pb = filtered[i];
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

class _PeopleFilterPill extends StatelessWidget {
  const _PeopleFilterPill({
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
