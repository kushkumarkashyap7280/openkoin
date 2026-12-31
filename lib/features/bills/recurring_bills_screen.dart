import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/currency/currency_presets.dart';
import '../../core/theme/openkoin_theme.dart';
import '../../data/database/database_queries.dart';
import '../../data/providers/database_providers.dart';
import '../../shared/widgets/confirm_dialog.dart';
import '../../shared/widgets/glass_widgets.dart';
import '../../shared/widgets/slide_up_page.dart';

class RecurringBillsScreen extends ConsumerStatefulWidget {
  const RecurringBillsScreen({super.key});

  @override
  ConsumerState<RecurringBillsScreen> createState() =>
      _RecurringBillsScreenState();
}

class _RecurringBillsScreenState extends ConsumerState<RecurringBillsScreen> {
  String _statusFilter = 'All';

  static const _starterBills = [
    'Mobile Recharge',
    'Room Rent',
    'Electricity',
    'Gas / Wi-Fi',
    'EMI',
  ];

  String _currentMonthKey() {
    final now = DateTime.now();
    return '${now.year}-${now.month.toString().padLeft(2, '0')}';
  }

  String _dueStatus(int dueDay, int todayDay) {
    final diff = dueDay - todayDay;
    if (diff == 0) return 'Due today';
    if (diff > 0) return 'Due in ${diff}d';
    return 'Overdue by ${diff.abs()}d';
  }

  Future<void> _showAddBillSheet(
    BuildContext context,
    WidgetRef ref, {
    String initialTitle = '',
  }) async {
    final t = context.koinTheme;
    final titleCtrl = TextEditingController(text: initialTitle);
    final amountCtrl = TextEditingController();
    final dueCtrl = TextEditingController(text: '1');

    await pushSlideUpPage<void>(
      context,
      Builder(
        builder: (ctx) => SlideUpFormScaffold(
          title: 'New Monthly Bill',
          subtitle: 'Recharge, rent, electricity, or Wi-Fi',
          bottomBar: SizedBox(
            width: double.infinity,
            child: FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: t.inkStrong,
                foregroundColor: t.onInk,
                padding: const EdgeInsets.symmetric(vertical: 15),
                shape: const StadiumBorder(),
              ),
              onPressed: () async {
                final title = titleCtrl.text.trim();
                final amount = double.tryParse(amountCtrl.text.trim());
                final due = int.tryParse(dueCtrl.text.trim()) ?? 1;
                if (title.isEmpty || amount == null || amount <= 0) return;
                await ref.read(appDatabaseProvider).addRecurringBill(
                      title: title,
                      amount: amount,
                      dueDay: due,
                    );
                if (ctx.mounted) Navigator.of(ctx).pop();
              },
              child: const Text('Add Bill'),
            ),
          ),
          child: Column(
            children: [
              TextField(
                controller: titleCtrl,
                decoration: InputDecoration(
                  labelText: 'Bill Name (e.g. Mobile Recharge)',
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(18),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: amountCtrl,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      decoration: InputDecoration(
                        labelText: 'Amount',
                        filled: true,
                        fillColor: Colors.white,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(18),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: dueCtrl,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        labelText: 'Pay Day (1-28)',
                        filled: true,
                        fillColor: Colors.white,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(18),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = context.koinTheme;
    final symbol = ref.watch(currencySymbolProvider);
    final code = ref.watch(currencyCodeProvider);
    final allBills = ref.watch(recurringBillsProvider).valueOrNull ?? const [];
    final monthKey = _currentMonthKey();
    final todayDay = DateTime.now().day;
    final unpaidTotal = allBills
        .where((b) => b.lastPaidMonth != monthKey)
        .fold<double>(0, (s, b) => s + b.amount);
    final bills = allBills.where((b) {
      final isPaid = b.lastPaidMonth == monthKey;
      if (_statusFilter == 'Unpaid' && isPaid) return false;
      if (_statusFilter == 'Paid' && !isPaid) return false;
      return true;
    }).toList();
    final tints = [t.pastelOrange, t.pastelLilac, t.pastelMint, t.pastelBlue];

    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 6, 18, 130),
      children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: t.pastelOrange,
            borderRadius: BorderRadius.circular(28),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${allBills.length} Monthly ${allBills.length == 1 ? 'Bill' : 'Bills'}',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                        color: t.onHero,
                      ),
                    ),
                    Text(
                      allBills.isEmpty
                          ? 'One tap marks paid & saves the entry.'
                          : '${formatMoney(unpaidTotal, symbol)} unpaid this month',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: allBills.isEmpty
                            ? FontWeight.w400
                            : FontWeight.w600,
                        color: t.onHero.withValues(alpha: 0.8),
                      ),
                    ),
                  ],
                ),
              ),
              GestureDetector(
                onTap: () => _showAddBillSheet(context, ref),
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
                      Icon(Icons.add_rounded, size: 17, color: t.onInk),
                      const SizedBox(width: 4),
                      Text(
                        'Add Bill',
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
        if (allBills.isNotEmpty) ...[
          const SizedBox(height: 12),
          Row(
            children: [
              for (final opt in const ['All', 'Unpaid', 'Paid'])
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: GestureDetector(
                    onTap: () => setState(() => _statusFilter = opt),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 160),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: _statusFilter == opt
                            ? t.inkStrong
                            : Colors.white,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: _statusFilter == opt
                              ? t.inkStrong
                              : const Color(0xFF0F172A).withValues(alpha: 0.10),
                        ),
                      ),
                      child: Text(
                        opt,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color:
                              _statusFilter == opt ? t.onInk : t.textPrimary,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
        const SizedBox(height: 14),
        if (allBills.isEmpty)
          GlassCard(
            borderRadius: 26,
            padding: const EdgeInsets.all(22),
            child: Column(
              children: [
                Text(
                  'No monthly bills yet. Quick-add one below:',
                  style: TextStyle(fontSize: 13, color: t.textMuted),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  alignment: WrapAlignment.center,
                  children: _starterBills.map((label) {
                    return ActionChip(
                      label: Text(label),
                      onPressed: () => _showAddBillSheet(
                        context,
                        ref,
                        initialTitle: label,
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
          )
        else if (bills.isEmpty)
          GlassCard(
            borderRadius: 26,
            padding: const EdgeInsets.all(22),
            child: Text(
              'No $_statusFilter bills this month.',
              style: TextStyle(fontSize: 13, color: t.textMuted),
              textAlign: TextAlign.center,
            ),
          ),
        for (var i = 0; i < bills.length; i++) ...[
          Builder(
            builder: (context) {
              final bill = bills[i];
              final isPaid = bill.lastPaidMonth == monthKey;
              final status =
                  isPaid ? 'Paid' : _dueStatus(bill.dueDay, todayDay);
              final isOverdue = !isPaid && bill.dueDay < todayDay;

              return Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: tints[(i + 1) % tints.length],
                  borderRadius: BorderRadius.circular(26),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: t.inkStrong,
                      ),
                      child: Icon(Icons.repeat_rounded, size: 20, color: t.onInk),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            bill.title,
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              color: t.onHero,
                            ),
                          ),
                          Text(
                            '${formatMoney(bill.amount, symbol)} • $status',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: isOverdue
                                  ? FontWeight.w800
                                  : FontWeight.w500,
                              color: isOverdue
                                  ? t.negative
                                  : t.onHero.withValues(alpha: 0.78),
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (isPaid)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 7,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.55),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          'Paid',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: t.positive,
                          ),
                        ),
                      )
                    else
                      GestureDetector(
                        onTap: () async {
                          final prevMonth = bill.lastPaidMonth;
                          final db = ref.read(appDatabaseProvider);
                          final txId = await db.markRecurringBillPaid(
                            bill: bill,
                            monthKey: monthKey,
                            currencyCode: code,
                          );
                          if (!context.mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('${bill.title} marked paid'),
                              action: SnackBarAction(
                                label: 'Undo',
                                onPressed: () => db.undoMarkRecurringBillPaid(
                                  billId: bill.id,
                                  previousPaidMonth: prevMonth,
                                  createdTransactionId: txId,
                                ),
                              ),
                            ),
                          );
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 9,
                          ),
                          decoration: BoxDecoration(
                            color: t.inkStrong,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            'Mark Paid',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: t.onInk,
                            ),
                          ),
                        ),
                      ),
                    IconButton(
                      icon: Icon(
                        Icons.delete_outline_rounded,
                        size: 19,
                        color: t.onHero.withValues(alpha: 0.7),
                      ),
                      onPressed: () async {
                        final ok = await showConfirmDialog(
                          context,
                          title: 'Delete "${bill.title}"?',
                          message:
                              'This removes the monthly bill. Past paid entries stay safe.',
                        );
                        if (ok) {
                          await ref
                              .read(appDatabaseProvider)
                              .deleteRecurringBill(bill.id);
                        }
                      },
                    ),
                  ],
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
