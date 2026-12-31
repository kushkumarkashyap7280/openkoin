import '../data/database/app_database.dart';

class PersonBalance {
  const PersonBalance({
    required this.person,
    required this.totalCredit,
    required this.totalDebit,
    required this.totalSettled,
    required this.entries,
  });

  final PeopleData person;
  final double totalCredit; // Lent / You'll get
  final double totalDebit; // Borrowed / You owe
  final double totalSettled; // Payments settled
  final List<LedgerEntry> entries;

  /// Positive => person owes you; Negative => you owe person.
  double get netBalance {
    final raw = totalCredit - totalDebit;
    if (raw > 0) return (raw - totalSettled);
    if (raw < 0) return (raw + totalSettled);
    return 0;
  }
}

class LedgerSummary {
  const LedgerSummary({
    required this.totalToReceive,
    required this.totalToPay,
    required this.peopleBalances,
  });

  final double totalToReceive;
  final double totalToPay;
  final List<PersonBalance> peopleBalances;

  double get overallNet => totalToReceive - totalToPay;
}

LedgerSummary calculateLedgerSummary({
  required List<PeopleData> people,
  required List<LedgerEntry> entries,
}) {
  final grouped = <int, List<LedgerEntry>>{};
  for (final e in entries) {
    grouped.putIfAbsent(e.personId, () => []).add(e);
  }

  double receive = 0;
  double pay = 0;
  final balances = <PersonBalance>[];

  for (final p in people) {
    final list = grouped[p.id] ?? const [];
    double credit = 0;
    double debit = 0;
    double settled = 0;
    for (final e in list) {
      if (e.type == 'credit') {
        credit += e.amount;
      } else if (e.type == 'debit') {
        debit += e.amount;
      } else {
        settled += e.amount;
      }
    }
    final pb = PersonBalance(
      person: p,
      totalCredit: credit,
      totalDebit: debit,
      totalSettled: settled,
      entries: list,
    );
    if (pb.netBalance > 0) {
      receive += pb.netBalance;
    } else if (pb.netBalance < 0) {
      pay += pb.netBalance.abs();
    }
    balances.add(pb);
  }

  return LedgerSummary(
    totalToReceive: receive,
    totalToPay: pay,
    peopleBalances: balances,
  );
}
