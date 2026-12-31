import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme/openkoin_theme.dart';
import '../../data/providers/database_providers.dart';
import '../../shared/widgets/glass_widgets.dart';
import 'settings_cards.dart';
import 'settings_security_card.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  final _symbolController = TextEditingController();
  final _codeController = TextEditingController();
  final _targetController = TextEditingController();
  bool _initialized = false;

  @override
  void dispose() {
    _symbolController.dispose();
    _codeController.dispose();
    _targetController.dispose();
    super.dispose();
  }

  Future<void> _saveCurrency() async {
    final symbol = _symbolController.text.trim();
    final code = _codeController.text.trim();
    if (symbol.isEmpty || code.isEmpty) return;

    await ref.read(appDatabaseProvider).updateCurrency(
          symbol: symbol,
          code: code,
        );
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Currency updated to $symbol $code')),
      );
    }
  }

  Future<void> _saveTarget() async {
    final value = double.tryParse(_targetController.text.trim());
    if (value == null || value < 0) return;
    await ref.read(appDatabaseProvider).updateMonthlyTarget(value);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            value == 0
                ? 'Limit cleared — tracking only mode'
                : 'Budget target saved',
          ),
        ),
      );
    }
  }

  Future<void> _pickCustomRange() async {
    final config = ref.read(budgetPeriodProvider);
    final now = DateTime.now();
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
      initialDateRange: DateTimeRange(
        start: config.customStart ?? now,
        end: config.customEnd ?? now.add(const Duration(days: 13)),
      ),
    );
    if (picked != null) {
      ref
          .read(budgetPeriodProvider.notifier)
          .setCustomRange(picked.start, picked.end);
    }
  }

  @override
  Widget build(BuildContext context) {
    final settingsAsync = ref.watch(settingsStreamProvider);
    final settings = settingsAsync.valueOrNull;
    final period = ref.watch(budgetPeriodProvider);
    final range = ref.watch(activeBudgetRangeProvider);

    settingsAsync.whenData((s) {
      if (!_initialized) {
        _symbolController.text = s.currencySymbol;
        _codeController.text = s.currencyCode;
        _targetController.text = s.monthlyTarget.toStringAsFixed(0);
        _initialized = true;
      }
    });

    final activeCode = _codeController.text.trim().toUpperCase();

    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 6, 18, 130),
      children: [
        SettingsSecurityCard(settings: settings),
        const SizedBox(height: 14),
        BudgetPeriodSettingsCard(
          period: period,
          range: range,
          onSelectMode: (m) =>
              ref.read(budgetPeriodProvider.notifier).setMode(m),
          onPickCustomRange: _pickCustomRange,
          onToggleAutoRepeat: (v) =>
              ref.read(budgetPeriodProvider.notifier).setAutoRepeat(v),
        ),
        const SizedBox(height: 14),
        BudgetTargetSettingsCard(
          symbol: _symbolController.text,
          controller: _targetController,
          onSave: _saveTarget,
        ),
        const SizedBox(height: 14),
        CurrencySettingsCard(
          symbolController: _symbolController,
          codeController: _codeController,
          activeCode: activeCode,
          onSelectPreset: (preset) => setState(() {
            _symbolController.text = preset.symbol;
            _codeController.text = preset.code;
          }),
          onSave: _saveCurrency,
        ),
        const SizedBox(height: 14),
        _AppUpdatesSettingsCard(onTap: () => context.go('/updates')),
      ],
    );
  }
}

class _AppUpdatesSettingsCard extends StatelessWidget {
  const _AppUpdatesSettingsCard({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.koinTheme;
    return GlassCard(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      onTap: onTap,
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: t.pastelBlue,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(Icons.system_update_rounded, size: 20, color: t.inkStrong),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'App Updates',
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                    color: t.inkStrong,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Check GitHub Releases (optional)',
                  style: TextStyle(fontSize: 12, color: t.textMuted),
                ),
              ],
            ),
          ),
          Icon(Icons.chevron_right_rounded, color: t.textMuted),
        ],
      ),
    );
  }
}
