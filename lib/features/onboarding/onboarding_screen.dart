import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/currency/currency_presets.dart';
import '../../core/theme/openkoin_theme.dart';
import '../../core/theme/theme_controller.dart';
import '../../data/providers/database_providers.dart';
import '../../domain/budget_period.dart';
import 'onboarding_steps.dart';

class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  int _step = 0;
  BudgetPeriodMode _selectedMode = BudgetPeriodMode.monthly;
  final _symbolController = TextEditingController(text: '₹');
  final _codeController = TextEditingController(text: 'INR');
  final _targetController = TextEditingController();
  bool _saving = false;

  @override
  void dispose() {
    _symbolController.dispose();
    _codeController.dispose();
    _targetController.dispose();
    super.dispose();
  }

  void _selectPreset(CurrencyPreset preset) {
    setState(() {
      _symbolController.text = preset.symbol;
      _codeController.text = preset.code;
    });
  }

  Future<void> _finish({bool skipLimit = false}) async {
    final symbol = _symbolController.text.trim();
    final code = _codeController.text.trim().toUpperCase();
    final parsed = double.tryParse(_targetController.text.trim()) ?? 0;
    final target = (!skipLimit && parsed > 0) ? parsed : 0.0;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    setState(() => _saving = true);
    try {
      final db = ref.read(appDatabaseProvider);
      final palette = ref.read(themePaletteProvider);
      await db.completeOnboarding(
        currencySymbol: symbol.isEmpty ? '₹' : symbol,
        currencyCode: code.isEmpty ? 'CUSTOM' : code,
        monthlyTarget: target,
        themePalette: palette.name,
        trackingStartDate: today,
        budgetPeriodMode: _selectedMode.name,
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.koinTheme;
    final symbol = _symbolController.text.trim().isEmpty
        ? '₹'
        : _symbolController.text.trim();

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
        statusBarBrightness: Brightness.light,
        systemNavigationBarColor: Color(0xFFFAFBFD),
        systemNavigationBarIconBrightness: Brightness.dark,
      ),
      child: Scaffold(
        backgroundColor: const Color(0xFFFAFBFD),
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(2, (i) {
                    final active = i == _step;
                    return AnimatedContainer(
                      duration: const Duration(milliseconds: 260),
                      margin: const EdgeInsets.symmetric(horizontal: 4),
                      width: active ? 32 : 9,
                      height: 8,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(999),
                        color: active
                            ? t.inkStrong
                            : const Color(0xFF0F1115).withValues(alpha: 0.14),
                      ),
                    );
                  }),
                ),
                const SizedBox(height: 22),
                Expanded(
                  child: SingleChildScrollView(
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 280),
                      transitionBuilder: (child, anim) => FadeTransition(
                        opacity: anim,
                        child: SlideTransition(
                          position: Tween<Offset>(
                            begin: const Offset(0.05, 0),
                            end: Offset.zero,
                          ).animate(CurvedAnimation(
                            parent: anim,
                            curve: Curves.easeOutCubic,
                          )),
                          child: child,
                        ),
                      ),
                      child: _step == 0
                          ? OnboardingCurrencyStep(
                              symbolController: _symbolController,
                              codeController: _codeController,
                              onSelectPreset: _selectPreset,
                              onChanged: () => setState(() {}),
                            )
                          : OnboardingTargetStep(
                              symbol: symbol,
                              mode: _selectedMode,
                              targetController: _targetController,
                              onModeChanged: (mode) => setState(() {
                                _selectedMode = mode;
                                _targetController.clear();
                              }),
                              onSkipLimit: _saving
                                  ? null
                                  : () => _finish(skipLimit: true),
                            ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    if (_step > 0) ...[
                      Expanded(
                        child: GestureDetector(
                          onTap: () => setState(() => _step -= 1),
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 15),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(
                                color: const Color(0xFF0F1115)
                                    .withValues(alpha: 0.12),
                              ),
                            ),
                            child: const Center(
                              child: Text(
                                'Back',
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                    ],
                    Expanded(
                      flex: 2,
                      child: GestureDetector(
                        onTap: _saving
                            ? null
                            : () {
                                if (_step < 1) {
                                  setState(() => _step += 1);
                                } else {
                                  _finish();
                                }
                              },
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          decoration: BoxDecoration(
                            color: t.inkStrong,
                            borderRadius: BorderRadius.circular(999),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.16),
                                blurRadius: 14,
                                offset: const Offset(0, 6),
                              ),
                            ],
                          ),
                          child: Center(
                            child: Text(
                              _saving
                                  ? 'Setting up...'
                                  : _step < 1
                                      ? 'Continue'
                                      : 'Start Using OpenKoin',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                                color: t.onInk,
                              ),
                            ),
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
      ),
    );
  }
}
