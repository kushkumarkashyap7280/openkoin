import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/currency/currency_presets.dart';
import '../../core/theme/openkoin_theme.dart';
import '../../data/database/app_database.dart';
import '../../data/database/database_queries.dart';
import '../../data/providers/database_providers.dart';
import '../../domain/budget_calculator.dart';
import '../../shared/widgets/confirm_dialog.dart';
import '../../shared/widgets/glass_widgets.dart';
import '../transactions/quick_add_sheet.dart';
import 'budgets_screen.dart';

class BudgetDetailScreen extends ConsumerStatefulWidget {
  const BudgetDetailScreen({
    super.key,
    required this.category,
    required this.cardTint,
    required this.onEdit,
  });

  final Category category;
  final Color cardTint;
  final VoidCallback onEdit;

  @override
  ConsumerState<BudgetDetailScreen> createState() => _BudgetDetailScreenState();
}

class _BudgetDetailScreenState extends ConsumerState<BudgetDetailScreen> {
  String _modeFilter = 'All';

  @override
  Widget build(BuildContext context) {
    final t = context.koinTheme;
    final symbol = ref.watch(currencySymbolProvider);
    final settings = ref.watch(settingsStreamProvider).valueOrNull;
    final target = settings?.monthlyTarget ?? 25000;
    final categories =
        ref.watch(activeCategoriesProvider).valueOrNull ?? const [];
    final liveCategory = categories
        .where((c) => c.id == widget.category.id)
        .firstOrNull;
    final cat = liveCategory ?? widget.category;

    final periodTx = ref.watch(periodTransactionsProvider);
    final catTx = periodTx.where((tx) => tx.categoryId == cat.id).toList();
    final filteredTx = _modeFilter == 'All'
        ? catTx
        : catTx.where((tx) => tx.paymentMode == _modeFilter).toList();

    final limit = computeBucketLimit(cat, target);
    final spent = catTx.fold<double>(0, (s, tx) => s + tx.amount);
    final remaining = limit - spent;
    final ratio = limit <= 0 ? (spent > 0 ? 1.0 : 0.0) : (spent / limit);
    final pct = (ratio * 100).round();

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: AmbientGlassBackdrop(
        child: SafeArea(
          child: Column(
            children: [
              // Clean Reference-Style Top Bar: Back Circle + Title + Edit Circle
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 12, 18, 12),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    GlassCard(
                      borderRadius: 999,
                      strong: true,
                      padding: EdgeInsets.zero,
                      onTap: () => Navigator.of(context).pop(),
                      child: const SizedBox(
                        width: 44,
                        height: 44,
                        child: Icon(Icons.arrow_back_rounded, size: 22),
                      ),
                    ),
                    Expanded(
                      child: Text(
                        cat.name,
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    GlassCard(
                      borderRadius: 999,
                      strong: true,
                      padding: EdgeInsets.zero,
                      onTap: widget.onEdit,
                      child: const SizedBox(
                        width: 44,
                        height: 44,
                        child: Icon(Icons.edit_outlined, size: 20),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(18, 4, 18, 32),
                  children: [
                    // Pastel Category Hero Card
                    Container(
                      padding: const EdgeInsets.all(22),
                      decoration: BoxDecoration(
                        color: widget.cardTint,
                        borderRadius: BorderRadius.circular(32),
                        boxShadow: [
                          BoxShadow(
                            color: widget.cardTint.withValues(alpha: 0.34),
                            blurRadius: 18,
                            offset: const Offset(0, 8),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              CategoryBadge(
                                name: cat.name,
                                colorHex: cat.colorHex,
                                size: 46,
                                fallbackColor: t.inkStrong,
                              ),
                              SizedBox(
                                width: 58,
                                height: 58,
                                child: CustomPaint(
                                  painter: _DetailRingPainter(
                                    ratio: ratio.clamp(0.0, 1.0),
                                    color: t.onHero,
                                    track: t.onHero.withValues(alpha: 0.22),
                                  ),
                                  child: Center(
                                    child: Text(
                                      '$pct%',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w800,
                                        color: t.onHero,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          Text(
                            remaining >= 0
                                ? 'Left in ${cat.name}'
                                : 'Over Budget in ${cat.name}',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: t.onHero.withValues(alpha: 0.78),
                            ),
                          ),
                          Text(
                            formatMoney(remaining.abs(), symbol),
                            style: TextStyle(
                              fontSize: 34,
                              fontWeight: FontWeight.w900,
                              letterSpacing: -0.9,
                              color: t.onHero,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${formatMoney(spent, symbol)} spent of ${formatMoney(limit, symbol)}',
                            style: TextStyle(
                              fontSize: 12.5,
                              color: t.onHero.withValues(alpha: 0.8),
                            ),
                          ),
                          if (cat.rollover && remaining > 0) ...[
                            const SizedBox(height: 14),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                color: t.inkStrong,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                'Saved achievement: ${formatMoney(remaining, symbol)}',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: t.onInk,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'History & Filters',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          '${filteredTx.length} entries',
                          style: TextStyle(fontSize: 12.5, color: t.textMuted),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: ['All', ...kPaymentModes].map((mode) {
                          final selected = _modeFilter == mode;
                          return Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: GestureDetector(
                              onTap: () => setState(() => _modeFilter = mode),
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 160),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 18,
                                  vertical: 10,
                                ),
                                decoration: BoxDecoration(
                                  color:
                                      selected ? t.inkStrong : t.glassSurface,
                                  borderRadius: BorderRadius.circular(999),
                                  border: Border.all(
                                    color: selected
                                        ? Colors.transparent
                                        : t.glassBorder,
                                  ),
                                ),
                                child: Text(
                                  mode,
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: selected ? t.onInk : t.textPrimary,
                                  ),
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                    const SizedBox(height: 14),
                    if (filteredTx.isEmpty)
                      GlassCard(
                        borderRadius: 24,
                        padding: const EdgeInsets.all(24),
                        child: Text(
                          'No expenses recorded in ${cat.name} for this filter yet.',
                          style: TextStyle(fontSize: 13, color: t.textMuted),
                          textAlign: TextAlign.center,
                        ),
                      )
                    else
                      for (final tx in filteredTx) ...[
                        GlassCard(
                          borderRadius: 22,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 14,
                          ),
                          onTap: () => showQuickAddSheet(context, existing: tx),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      tx.note.isNotEmpty ? tx.note : cat.name,
                                      style: const TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      '${tx.date.day}/${tx.date.month}/${tx.date.year} • ${tx.paymentMode}',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: t.textMuted,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Text(
                                '-${formatMoney(tx.amount, symbol)}',
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              IconButton(
                                icon: Icon(
                                  Icons.delete_outline_rounded,
                                  size: 20,
                                  color: t.textMuted,
                                ),
                                onPressed: () async {
                                  final ok = await showConfirmDialog(
                                    context,
                                    title: 'Delete Entry?',
                                    message:
                                        'Remove ${formatMoney(tx.amount, symbol)} from ${cat.name}?',
                                  );
                                  if (!ok) return;
                                  final db = ref.read(appDatabaseProvider);
                                  await db.deleteTransaction(tx.id);
                                  if (!context.mounted) return;
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: const Text('Entry deleted'),
                                      action: SnackBarAction(
                                        label: 'Undo',
                                        onPressed: () =>
                                            db.restoreTransaction(tx),
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 10),
                      ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DetailRingPainter extends CustomPainter {
  const _DetailRingPainter({
    required this.ratio,
    required this.color,
    required this.track,
  });

  final double ratio;
  final Color color;
  final Color track;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 4;
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = track
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4.5,
    );
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      math.pi * 2 * ratio,
      false,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4.5
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(covariant _DetailRingPainter old) =>
      old.ratio != ratio || old.color != color;
}
