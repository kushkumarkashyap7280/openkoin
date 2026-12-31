import 'package:flutter/material.dart';
import '../../core/currency/currency_presets.dart';
import '../../core/theme/openkoin_theme.dart';
import '../../domain/ledger_calculator.dart';

class PersonCard extends StatelessWidget {
  const PersonCard({
    super.key,
    required this.pb,
    required this.symbol,
    required this.cardTint,
    required this.onAddEntry,
    required this.onSettle,
    required this.onCopyReminder,
  });

  final PersonBalance pb;
  final String symbol;
  final Color cardTint;
  final VoidCallback onAddEntry;
  final VoidCallback onSettle;
  final VoidCallback onCopyReminder;

  @override
  Widget build(BuildContext context) {
    final t = context.koinTheme;
    final ink = t.onHero;
    final net = pb.netBalance;
    final label = net > 0
        ? "You'll Get"
        : net < 0
            ? 'You Owe'
            : 'Settled';
    final initials = pb.person.name
        .trim()
        .split(RegExp(r'\s+'))
        .take(2)
        .map((e) => e.isNotEmpty ? e[0].toUpperCase() : '')
        .join();

    return GestureDetector(
      onTap: onAddEntry,
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: cardTint,
          borderRadius: BorderRadius.circular(28),
        ),
        child: Column(
          children: [
            Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: t.inkStrong,
                  ),
                  child: Center(
                    child: Text(
                      initials.isEmpty ? '?' : initials,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: t.onInk,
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
                        pb.person.name,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: ink,
                        ),
                      ),
                      Text(
                        '${pb.entries.length} ${pb.entries.length == 1 ? 'entry' : 'entries'}${pb.person.phone.isNotEmpty ? ' • ${pb.person.phone}' : ''}',
                        style: TextStyle(
                          fontSize: 11.5,
                          color: ink.withValues(alpha: 0.72),
                        ),
                      ),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      label,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: ink.withValues(alpha: 0.72),
                      ),
                    ),
                    Text(
                      formatMoney(net.abs(), symbol),
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                        color: ink,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                GestureDetector(
                  onTap: onCopyReminder,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.45),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      'Remind',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: ink,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                GestureDetector(
                  onTap: onSettle,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: t.inkStrong,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      'Settle',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: t.onInk,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
