import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/currency/currency_presets.dart';
import '../../core/theme/openkoin_theme.dart';
import '../../data/database/app_database.dart';
import '../../data/database/database_queries.dart';
import '../../data/providers/database_providers.dart';
import '../../domain/budget_calculator.dart';
import '../../shared/widgets/confirm_dialog.dart';
import '../../shared/widgets/slide_up_page.dart';
import 'budget_cards.dart';
import 'category_icons.dart';

Future<void> showTransferAchievementSheet(
  BuildContext context,
  WidgetRef ref,
  double savedAmount,
  String symbol,
) async {
  final t = context.koinTheme;
  final goals = ref.read(savingsGoalsProvider).valueOrNull ?? const [];
  final amountCtrl = TextEditingController(text: savedAmount.toStringAsFixed(0));

  await pushSlideUpPage<void>(
    context,
    SlideUpFormScaffold(
      title: 'Move Extra Money',
      subtitle: 'Put leftover budget into a Savings Goal',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: t.pastelMint,
              borderRadius: BorderRadius.circular(24),
            ),
            child: Text(
              'You saved ${formatMoney(savedAmount, symbol)} from unused limits. Move any amount into a goal below.',
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
                color: t.onHero,
                height: 1.4,
              ),
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: amountCtrl,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(
              labelText: 'Amount to move',
              prefixText: '$symbol ',
              filled: true,
              fillColor: t.glassStrong,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(18),
              ),
            ),
          ),
          const SizedBox(height: 16),
          if (goals.isEmpty)
            Text(
              'No Goals created yet. Open the Goals tab above to make one first.',
              style: TextStyle(fontSize: 13, color: t.textMuted),
            )
          else
            for (final g in goals)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Builder(
                  builder: (ctx) => SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: t.inkStrong,
                        foregroundColor: t.onInk,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: const StadiumBorder(),
                      ),
                      onPressed: () async {
                        final delta =
                            double.tryParse(amountCtrl.text.trim()) ?? 0;
                        if (delta <= 0) return;
                        await ref
                            .read(appDatabaseProvider)
                            .addGoalContribution(goal: g, delta: delta);
                        if (ctx.mounted) {
                          Navigator.of(ctx).pop();
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                'Moved ${formatMoney(delta, symbol)} to "${g.title}"',
                              ),
                            ),
                          );
                        }
                      },
                      child: Text('Move to ${g.title}'),
                    ),
                  ),
                ),
              ),
        ],
      ),
    ),
  );
}

Future<void> showQuickSplitSheet(
  BuildContext context,
  WidgetRef ref,
  double target,
  String symbol,
) async {
  final t = context.koinTheme;

  await pushSlideUpPage<void>(
    context,
    Builder(
      builder: (ctx) => SlideUpFormScaffold(
        title: 'Auto-Split Money',
        subtitle: 'Divide ${formatMoney(target, symbol)} in one tap',
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Pick a simple plan below. Past entries stay safe — only active category limits update.',
              style: TextStyle(fontSize: 13, color: t.textMuted, height: 1.4),
            ),
            const SizedBox(height: 16),
            for (var i = 0; i < kBudgetSplitPresets.length; i++) ...[
              BudgetPresetCard(
                preset: kBudgetSplitPresets[i],
                target: target,
                symbol: symbol,
                tint: t.pastelCycle[i % t.pastelCycle.length],
                onApply: () async {
                  final preset = kBudgetSplitPresets[i];
                  final confirmed = await showConfirmDialog(
                    ctx,
                    title: 'Use ${preset.title}?',
                    message:
                        'Current categories will be hidden (past entries stay safe) and replaced with this split.',
                    confirmLabel: 'Use Plan',
                    destructive: false,
                  );
                  if (!confirmed) return;

                  final db = ref.read(appDatabaseProvider);
                  final existing =
                      ref.read(activeCategoriesProvider).valueOrNull ?? const [];
                  for (final c in existing) {
                    await db.archiveCategory(c.id);
                  }
                  for (final slice in preset.slices) {
                    await db.addCategory(
                      name: slice.name,
                      iconKey: slice.iconKey,
                      colorHex: slice.colorHex,
                      allocationType: 'percent',
                      allocationValue: slice.percent,
                      rollover: slice.trackAchievement,
                    );
                  }
                  if (ctx.mounted) {
                    Navigator.of(ctx).pop();
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Applied ${preset.title}')),
                    );
                  }
                },
              ),
              const SizedBox(height: 14),
            ],
          ],
        ),
      ),
    ),
  );
}

Future<void> showBucketSheet(
  BuildContext context,
  WidgetRef ref, {
  Category? existing,
}) async {
  final t = context.koinTheme;
  final nameCtrl = TextEditingController(text: existing?.name ?? '');
  final valueCtrl = TextEditingController(
    text: existing != null ? existing.allocationValue.toStringAsFixed(0) : '1000',
  );
  String allocationType = existing?.allocationType ?? 'fixed';
  bool trackAchievement = existing?.rollover ?? false;
  String colorHex = existing?.colorHex ?? kCategoryColors.first;

  await pushSlideUpPage<void>(
    context,
    StatefulBuilder(
      builder: (ctx, setModal) => SlideUpFormScaffold(
        title: existing == null ? 'New Category' : 'Edit Category',
        subtitle: 'Just pick a name, color & limit',
        bottomBar: Row(
          children: [
            if (existing != null) ...[
              TextButton(
                onPressed: () async {
                  final confirmed = await showConfirmDialog(
                    ctx,
                    title: 'Remove "${existing.name}"?',
                    message:
                        'This hides the category from your limits. Past entries stay safe.',
                    confirmLabel: 'Remove',
                  );
                  if (!confirmed) return;
                  await ref
                      .read(appDatabaseProvider)
                      .archiveCategory(existing.id);
                  if (ctx.mounted) Navigator.of(ctx).pop();
                },
                child: Text('Remove', style: TextStyle(color: t.negative)),
              ),
              const SizedBox(width: 8),
            ],
            Expanded(
              child: FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: t.inkStrong,
                  foregroundColor: t.onInk,
                  padding: const EdgeInsets.symmetric(vertical: 15),
                  shape: const StadiumBorder(),
                ),
                onPressed: () async {
                  final name = nameCtrl.text.trim();
                  final val = double.tryParse(valueCtrl.text.trim());
                  if (name.isEmpty || val == null || val < 0) return;
                  final db = ref.read(appDatabaseProvider);
                  if (existing == null) {
                    await db.addCategory(
                      name: name,
                      iconKey: 'badge',
                      colorHex: colorHex,
                      allocationType: allocationType,
                      allocationValue: val,
                      rollover: trackAchievement,
                    );
                  } else {
                    await (db.update(db.categories)
                          ..where((c) => c.id.equals(existing.id)))
                        .write(
                      CategoriesCompanion(
                        name: Value(name),
                        colorHex: Value(colorHex),
                        allocationType: Value(allocationType),
                        allocationValue: Value(val),
                        rollover: Value(trackAchievement),
                      ),
                    );
                  }
                  if (ctx.mounted) Navigator.of(ctx).pop();
                },
                child: Text(
                  existing == null ? 'Save Category' : 'Save Changes',
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CategoryBadge(
                  name: nameCtrl.text,
                  colorHex: colorHex,
                  size: 48,
                  fallbackColor: t.inkStrong,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextField(
                    controller: nameCtrl,
                    onChanged: (_) => setModal(() {}),
                    decoration: InputDecoration(
                      labelText: 'Category Name',
                      hintText: 'e.g. Food, Fuel, Rent',
                      filled: true,
                      fillColor: t.glassStrong,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(18),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            Text('Color', style: TextStyle(fontSize: 12.5, color: t.textMuted)),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: kCategoryColors.map((hex) {
                final col = categoryColorFromHex(hex, t.accent);
                final selected = hex.toLowerCase() == colorHex.toLowerCase();
                return GestureDetector(
                  onTap: () => setModal(() => colorHex = hex),
                  child: Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: col,
                      border: Border.all(
                        color: selected ? t.textPrimary : Colors.transparent,
                        width: 2.5,
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 18),
            SegmentedButton<String>(
              segments: const [
                ButtonSegment(value: 'fixed', label: Text('Fixed Amount')),
                ButtonSegment(value: 'percent', label: Text('% of Target')),
              ],
              selected: {allocationType},
              onSelectionChanged: (s) =>
                  setModal(() => allocationType = s.first),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: valueCtrl,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(
                labelText: allocationType == 'percent'
                    ? 'Percentage (%)'
                    : 'Spending Limit',
                filled: true,
                fillColor: t.glassStrong,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(18),
                ),
              ),
            ),
            const SizedBox(height: 10),
            Material(
              color: Colors.transparent,
              child: SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text(
                  'Count leftover as Extra Saved',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                ),
                subtitle: Text(
                  'Shows unused money so you can move it to a Goal anytime.',
                  style: TextStyle(fontSize: 12, color: t.textMuted),
                ),
                value: trackAchievement,
                onChanged: (v) => setModal(() => trackAchievement = v),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
