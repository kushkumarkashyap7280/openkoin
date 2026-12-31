import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../core/currency/currency_presets.dart';
import '../../core/theme/openkoin_theme.dart';
import '../../domain/budget_period.dart';
import '../../shared/widgets/glass_widgets.dart';
import '../../shared/widgets/openkoin_logo.dart';

/// Step 1: Mint-hero Pastel Pocket Card welcome + animated budget pulse.
class OnboardingWelcomeStep extends StatelessWidget {
  const OnboardingWelcomeStep({super.key});

  @override
  Widget build(BuildContext context) {
    final t = context.koinTheme;
    return Column(
      key: const ValueKey('step-welcome'),
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(22, 26, 22, 26),
          decoration: BoxDecoration(
            color: t.pastelMint,
            borderRadius: BorderRadius.circular(32),
          ),
          child: Column(
            children: [
              TweenAnimationBuilder<double>(
                tween: Tween(begin: 0.0, end: 1.0),
                duration: const Duration(milliseconds: 900),
                curve: Curves.easeOutCubic,
                builder: (context, progress, _) => OpenKoinLogo(
                  size: 100,
                  progress: progress,
                  showTile: false,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'Welcome to OpenKoin',
                style: TextStyle(
                  fontSize: 27,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -0.7,
                  color: t.onHero,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 4),
              Text(
                'Your pocket, calmer. 100% offline.',
                style: TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w600,
                  color: t.onHero.withValues(alpha: 0.78),
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: t.pastelBlue,
            borderRadius: BorderRadius.circular(28),
          ),
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: 0.0, end: 1.0),
            duration: const Duration(milliseconds: 1000),
            curve: Curves.easeOutCubic,
            builder: (context, p, _) => Row(
              children: [
                SizedBox(
                  width: 96,
                  height: 96,
                  child: CustomPaint(
                    painter: _AnimatedRingPreviewPainter(
                      progress: p,
                      trackColor: t.onHero.withValues(alpha: 0.16),
                      primary: t.inkStrong,
                      secondary: t.pastelOrange,
                      positive: t.pastelMint,
                    ),
                    child: Center(
                      child: Text(
                        '${(p * 43).round()}%',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w900,
                          color: t.onHero,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 18),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _MiniLegendBar('Daily Food', 0.72 * p, t.inkStrong, t),
                      const SizedBox(height: 9),
                      _MiniLegendBar(
                        'Bills & Travel',
                        0.54 * p,
                        t.pastelOrange,
                        t,
                      ),
                      const SizedBox(height: 9),
                      _MiniLegendBar('Savings', 0.36 * p, t.pastelMint, t),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            _FeaturePill(Icons.lock_outline_rounded, 'Private', t.pastelLilac, t),
            const SizedBox(width: 8),
            _FeaturePill(Icons.people_outline_rounded, 'Ledger', t.pastelOrange, t),
            const SizedBox(width: 8),
            _FeaturePill(Icons.table_chart_outlined, 'Excel', t.pastelMint, t),
          ],
        ),
      ],
    );
  }
}

/// Step 2: Currency preset picker or custom symbol/code inputs.
class OnboardingCurrencyStep extends StatelessWidget {
  const OnboardingCurrencyStep({
    super.key,
    required this.symbolController,
    required this.codeController,
    required this.onSelectPreset,
    required this.onChanged,
  });

  final TextEditingController symbolController;
  final TextEditingController codeController;
  final ValueChanged<CurrencyPreset> onSelectPreset;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    final t = context.koinTheme;
    final symbol =
        symbolController.text.trim().isEmpty ? '₹' : symbolController.text.trim();
    final previewCode = codeController.text.trim().isEmpty
        ? 'CUSTOM'
        : codeController.text.trim().toUpperCase();

    return Column(
      key: const ValueKey('step-currency'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: t.pastelBlue,
            borderRadius: BorderRadius.circular(28),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Choose or Type Currency',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                  color: t.onHero,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Label only.',
                style: TextStyle(
                  fontSize: 13,
                  color: t.onHero.withValues(alpha: 0.78),
                ),
              ),
              const SizedBox(height: 14),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  color: t.inkStrong,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Preview',
                      style: TextStyle(
                        fontSize: 12,
                        color: t.onInk.withValues(alpha: 0.75),
                      ),
                    ),
                    Text(
                      '${formatMoney(25000, symbol)}  ($previewCode)',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: t.onInk,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        GlassCard(
          borderRadius: 26,
          strong: true,
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: kCurrencyPresets.map((preset) {
                  final selected =
                      codeController.text.trim().toUpperCase() == preset.code &&
                          symbolController.text.trim() == preset.symbol;
                  return GestureDetector(
                    onTap: () => onSelectPreset(preset),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 15,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(999),
                        color: selected ? t.inkStrong : t.glassStrong,
                        border: Border.all(
                          color: selected ? Colors.transparent : t.glassBorder,
                        ),
                      ),
                      child: Text(
                        preset.symbol == preset.code
                            ? preset.code
                            : '${preset.symbol} ${preset.code}',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: selected ? t.onInk : t.textPrimary,
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      key: const Key('currency_symbol_input'),
                      controller: symbolController,
                      onChanged: (_) => onChanged(),
                      decoration: InputDecoration(
                        labelText: 'Custom Symbol',
                        hintText: '₹, \$, Rs',
                        filled: true,
                        fillColor: t.glassStrong,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(18),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextField(
                      key: const Key('currency_code_input'),
                      controller: codeController,
                      textCapitalization: TextCapitalization.characters,
                      onChanged: (_) => onChanged(),
                      decoration: InputDecoration(
                        labelText: 'Custom Code',
                        hintText: 'INR, USD, CHF',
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
            ],
          ),
        ),
      ],
    );
  }
}

/// Step 2: Flexible spending limit setup (Daily / Weekly / Monthly) or Skip.
class OnboardingTargetStep extends StatelessWidget {
  const OnboardingTargetStep({
    super.key,
    required this.symbol,
    required this.mode,
    required this.targetController,
    required this.onModeChanged,
    required this.onSkipLimit,
  });

  final String symbol;
  final BudgetPeriodMode mode;
  final TextEditingController targetController;
  final ValueChanged<BudgetPeriodMode> onModeChanged;
  final VoidCallback? onSkipLimit;

  @override
  Widget build(BuildContext context) {
    final t = context.koinTheme;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final range = resolveBudgetRange(
      BudgetPeriodConfig(mode: mode),
      now: now,
      trackingStartDate: today,
    );
    final daysRemaining = range.totalDays;

    final List<int> presets;
    final String inputLabel;
    final String helperText;
    switch (mode) {
      case BudgetPeriodMode.daily:
        presets = const [200, 500, 1000];
        inputLabel = 'Limit per day';
        helperText = 'Tracks your spend day by day starting today.';
      case BudgetPeriodMode.weekly:
        presets = const [1500, 3000, 5000];
        inputLabel = 'Limit for this week';
        helperText =
            'Counts the $daysRemaining ${daysRemaining == 1 ? 'day' : 'days'} left this week. Full week starts Monday.';
      case BudgetPeriodMode.monthly:
      case BudgetPeriodMode.custom:
        presets = const [5000, 10000, 20000];
        inputLabel = daysRemaining < 28
            ? 'Left from today (${range.label})'
            : 'Limit this month';
        helperText = daysRemaining < 28
            ? 'Counts only the $daysRemaining ${daysRemaining == 1 ? 'day' : 'days'} left this month. Full month starts on the 1st.'
            : 'Change anytime inside Settings.';
    }

    return Column(
      key: const ValueKey('step-target'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            color: t.pastelOrange,
            borderRadius: BorderRadius.circular(28),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Start From Today',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                  color: t.onHero,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Start from today.',
                style: TextStyle(
                  fontSize: 13,
                  color: t.onHero.withValues(alpha: 0.78),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: const [
                  BudgetPeriodMode.daily,
                  BudgetPeriodMode.weekly,
                  BudgetPeriodMode.monthly,
                ].map((m) {
                  final selected = mode == m;
                  return Expanded(
                    child: Padding(
                      padding: EdgeInsets.only(
                        right: m == BudgetPeriodMode.monthly ? 0 : 6,
                      ),
                      child: GestureDetector(
                        key: Key('onboarding_mode_${m.name}'),
                        onTap: () => onModeChanged(m),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 160),
                          padding: const EdgeInsets.symmetric(vertical: 11),
                          decoration: BoxDecoration(
                            color: selected
                                ? t.inkStrong
                                : Colors.white.withValues(alpha: 0.65),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Center(
                            child: Text(
                              m.label,
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w800,
                                color: selected ? t.onInk : t.onHero,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 14),
              TextField(
                key: const Key('monthly_target_input'),
                controller: targetController,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w900,
                  color: t.onHero,
                ),
                decoration: InputDecoration(
                  labelText: inputLabel,
                  labelStyle: TextStyle(
                    color: t.onHero.withValues(alpha: 0.72),
                    fontWeight: FontWeight.w700,
                  ),
                  hintText: '0 (optional)',
                  hintStyle: TextStyle(
                    color: t.onHero.withValues(alpha: 0.45),
                  ),
                  prefixText: '$symbol ',
                  prefixStyle: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w900,
                    color: t.onHero,
                  ),
                  filled: true,
                  fillColor: Colors.white.withValues(alpha: 0.92),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: presets.map((val) {
                  return GestureDetector(
                    onTap: () => targetController.text = '$val',
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 13,
                        vertical: 7,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.85),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        '$symbol$val',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w800,
                          color: t.onHero,
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 10),
              Text(
                helperText,
                style: TextStyle(
                  fontSize: 12,
                  color: t.onHero.withValues(alpha: 0.78),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Center(
          child: TextButton(
            key: const Key('onboarding_skip_limit_button'),
            onPressed: onSkipLimit,
            child: Text(
              'Skip limit for now — just track spending',
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
                color: t.textPrimary,
                decoration: TextDecoration.underline,
              ),
            ),
          ),
        ),
        const SizedBox(height: 6),
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: t.pastelLilac,
            borderRadius: BorderRadius.circular(26),
          ),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: t.inkStrong,
                ),
                child: Icon(
                  Icons.palette_outlined,
                  size: 20,
                  color: t.onInk,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Clean Pastel Light Theme',
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w800,
                        color: t.onHero,
                      ),
                    ),
                    Text(
                      'Matched to your Pastel Pocket Card icon for easy daily reading.',
                      style: TextStyle(
                        fontSize: 12,
                        color: t.onHero.withValues(alpha: 0.78),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _AnimatedRingPreviewPainter extends CustomPainter {
  const _AnimatedRingPreviewPainter({
    required this.progress,
    required this.trackColor,
    required this.primary,
    required this.secondary,
    required this.positive,
  });

  final double progress;
  final Color trackColor;
  final Color primary;
  final Color secondary;
  final Color positive;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 9;
    final rect = Rect.fromCircle(center: center, radius: radius);
    const stroke = 12.0;

    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = trackColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke,
    );

    void drawSeg(double start, double sweep, Color color) {
      canvas.drawArc(
        rect,
        start,
        sweep * progress,
        false,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = stroke
          ..strokeCap = StrokeCap.round,
      );
    }

    drawSeg(-math.pi / 2, math.pi * 0.62, primary);
    drawSeg(-math.pi / 2 + math.pi * 0.72, math.pi * 0.44, secondary);
    drawSeg(-math.pi / 2 + math.pi * 1.26, math.pi * 0.30, positive);
  }

  @override
  bool shouldRepaint(covariant _AnimatedRingPreviewPainter old) =>
      old.progress != progress;
}

class _MiniLegendBar extends StatelessWidget {
  const _MiniLegendBar(this.label, this.value, this.color, this.tokens);

  final String label;
  final double value;
  final Color color;
  final OpenKoinThemeTokens tokens;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
            color: tokens.onHero,
          ),
        ),
        const SizedBox(height: 4),
        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: LinearProgressIndicator(
            value: value.clamp(0.0, 1.0),
            minHeight: 7,
            backgroundColor: tokens.onHero.withValues(alpha: 0.16),
            valueColor: AlwaysStoppedAnimation<Color>(color),
          ),
        ),
      ],
    );
  }
}

class _FeaturePill extends StatelessWidget {
  const _FeaturePill(this.icon, this.label, this.bg, this.tokens);

  final IconData icon;
  final String label;
  final Color bg;
  final OpenKoinThemeTokens tokens;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 15, color: tokens.onHero),
            const SizedBox(width: 5),
            Text(
              label,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w800,
                color: tokens.onHero,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
