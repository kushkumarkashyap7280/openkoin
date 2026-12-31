import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/currency/currency_presets.dart';
import '../../core/theme/openkoin_theme.dart';
import '../../data/database/app_database.dart';
import '../../data/database/database_queries.dart';
import '../../data/providers/database_providers.dart';
import '../../shared/widgets/confirm_dialog.dart';
import '../../shared/widgets/glass_widgets.dart';
import '../../shared/widgets/slide_up_page.dart';

class GoalsScreen extends ConsumerStatefulWidget {
  const GoalsScreen({super.key});

  @override
  ConsumerState<GoalsScreen> createState() => _GoalsScreenState();
}

class _GoalsScreenState extends ConsumerState<GoalsScreen> {
  String _statusFilter = 'All';

  Future<void> _showAddGoalSheet(BuildContext context, WidgetRef ref) async {
    final t = context.koinTheme;
    final titleCtrl = TextEditingController();
    final targetCtrl = TextEditingController();

    await pushSlideUpPage<void>(
      context,
      Builder(
        builder: (ctx) => SlideUpFormScaffold(
          title: 'New Savings Goal',
          subtitle: 'Save separately from daily spending',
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
                final target = double.tryParse(targetCtrl.text.trim());
                if (title.isEmpty || target == null || target <= 0) return;
                await ref.read(appDatabaseProvider).addSavingsGoal(
                      title: title,
                      targetAmount: target,
                    );
                if (ctx.mounted) Navigator.of(ctx).pop();
              },
              child: const Text('Save Goal'),
            ),
          ),
          child: Column(
            children: [
              TextField(
                controller: titleCtrl,
                decoration: InputDecoration(
                  labelText: 'Goal Name (e.g. Phone, Bike, Trip)',
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(18),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: targetCtrl,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(
                  labelText: 'Target Amount',
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(18),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _showSaveMoneySheet(
    BuildContext context,
    WidgetRef ref,
    SavingsGoal goal,
    String symbol,
  ) async {
    final t = context.koinTheme;
    final amountCtrl = TextEditingController();

    await pushSlideUpPage<void>(
      context,
      Builder(
        builder: (ctx) => SlideUpFormScaffold(
          title: 'Add Money to ${goal.title}',
          subtitle:
              '${formatMoney(goal.savedAmount, symbol)} saved of ${formatMoney(goal.targetAmount, symbol)}',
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
                final delta = double.tryParse(amountCtrl.text.trim()) ?? 0;
                if (delta <= 0) return;
                await ref
                    .read(appDatabaseProvider)
                    .addGoalContribution(goal: goal, delta: delta);
                if (ctx.mounted) Navigator.of(ctx).pop();
              },
              child: const Text('Add Money'),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [20, 50, 100, 500, 1000].map((v) {
                  return GestureDetector(
                    onTap: () => amountCtrl.text = '$v',
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: t.pastelMint,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        '+${formatMoney(v.toDouble(), symbol)}',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                          color: t.onHero,
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: amountCtrl,
                autofocus: true,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(
                  labelText: 'Or type any amount',
                  prefixText: '$symbol ',
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(18),
                  ),
                ),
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
    final allGoals = ref.watch(savingsGoalsProvider).valueOrNull ?? const [];
    final totalSaved = allGoals.fold<double>(0, (s, g) => s + g.savedAmount);
    final goals = allGoals.where((g) {
      final done = g.targetAmount > 0 && g.savedAmount >= g.targetAmount;
      if (_statusFilter == 'Active' && done) return false;
      if (_statusFilter == 'Done' && !done) return false;
      return true;
    }).toList();
    final tints = [t.pastelMint, t.pastelLilac, t.pastelBlue, t.pastelOrange];

    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 6, 18, 130),
      children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: t.pastelMint,
            borderRadius: BorderRadius.circular(28),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Total Saved',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: t.onHero.withValues(alpha: 0.78),
                      ),
                    ),
                    Text(
                      formatMoney(totalSaved, symbol),
                      style: TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.w900,
                        color: t.onHero,
                      ),
                    ),
                  ],
                ),
              ),
              GestureDetector(
                onTap: () => _showAddGoalSheet(context, ref),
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
                        'Add Goal',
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
        if (allGoals.isNotEmpty) ...[
          const SizedBox(height: 12),
          Row(
            children: [
              for (final opt in const ['All', 'Active', 'Done'])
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
        if (allGoals.isEmpty)
          GlassCard(
            borderRadius: 26,
            padding: const EdgeInsets.all(24),
            child: Text(
              'Save for a phone, bike, trip, or emergency fund separately from daily spending.',
              style: TextStyle(fontSize: 13, color: t.textMuted),
              textAlign: TextAlign.center,
            ),
          )
        else if (goals.isEmpty)
          GlassCard(
            borderRadius: 26,
            padding: const EdgeInsets.all(22),
            child: Text(
              'No $_statusFilter goals yet.',
              style: TextStyle(fontSize: 13, color: t.textMuted),
              textAlign: TextAlign.center,
            ),
          ),
        for (var i = 0; i < goals.length; i++) ...[
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: tints[(i + 1) % tints.length],
              borderRadius: BorderRadius.circular(26),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: t.inkStrong,
                      ),
                      child:
                          Icon(Icons.flag_rounded, size: 18, color: t.onInk),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            goals[i].title,
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: t.onHero,
                            ),
                          ),
                          Text(
                            '${formatMoney(goals[i].savedAmount, symbol)} of ${formatMoney(goals[i].targetAmount, symbol)}',
                            style: TextStyle(
                              fontSize: 12,
                              color: t.onHero.withValues(alpha: 0.78),
                            ),
                          ),
                        ],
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
                          title: 'Delete "${goals[i].title}"?',
                          message: 'This removes the savings goal tracker.',
                        );
                        if (ok) {
                          await ref
                              .read(appDatabaseProvider)
                              .deleteSavingsGoal(goals[i].id);
                        }
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: LinearProgressIndicator(
                    value: goals[i].targetAmount <= 0
                        ? 0
                        : (goals[i].savedAmount / goals[i].targetAmount)
                            .clamp(0.0, 1.0),
                    minHeight: 8,
                    backgroundColor: t.onHero.withValues(alpha: 0.16),
                    valueColor: AlwaysStoppedAnimation<Color>(t.inkStrong),
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      goals[i].savedAmount >= goals[i].targetAmount
                          ? 'Goal reached!'
                          : '${formatMoney(goals[i].targetAmount - goals[i].savedAmount, symbol)} more to go',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: t.onHero.withValues(alpha: 0.8),
                      ),
                    ),
                    GestureDetector(
                      key: Key('goal_save_money_${goals[i].id}'),
                      onTap: () => _showSaveMoneySheet(
                        context,
                        ref,
                        goals[i],
                        symbol,
                      ),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: t.inkStrong,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          '+ Save Money',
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
          const SizedBox(height: 12),
        ],
      ],
    );
  }
}
