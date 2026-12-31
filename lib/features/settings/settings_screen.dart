import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/currency/currency_presets.dart';
import '../../core/theme/openkoin_theme.dart';
import '../../core/theme/theme_controller.dart';
import '../../data/database/app_database.dart';
import '../../data/providers/database_providers.dart';
import '../../shared/widgets/glass_widgets.dart';
import '../../shared/widgets/koin_toast.dart';
import '../../shared/widgets/slide_up_page.dart';
import 'settings_cards.dart';
import 'settings_security_card.dart';

/// Clean, calm Settings hub: shows current values only and opens focused
/// slide-up sheets on tap so text fields never stay open or blinking.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  Future<void> _openAppearanceSheet(
    BuildContext context,
    WidgetRef ref,
  ) async {
    await pushSlideUpPage<void>(
      context,
      Consumer(
        builder: (ctx, ref, _) {
          final active = ref.watch(themePaletteProvider);
          return SlideUpFormScaffold(
            title: 'Appearance',
            subtitle: 'Choose app look',
            child: AppearanceSettingsCard(
              activePalette: active,
              onSelect: (p) {
                ref.read(themePaletteProvider.notifier).setPalette(p);
                showKoinToast(ctx, 'Theme set to ${p.label}');
              },
            ),
          );
        },
      ),
    );
  }

  Future<void> _openSecuritySheet(
    BuildContext context,
  ) async {
    await pushSlideUpPage<void>(
      context,
      Consumer(
        builder: (ctx, ref, _) {
          final settings = ref.watch(settingsStreamProvider).valueOrNull;
          return SlideUpFormScaffold(
            title: 'App Lock',
            subtitle: 'Password & fingerprint',
            child: SettingsSecurityCard(settings: settings),
          );
        },
      ),
    );
  }

  Future<void> _openBudgetSheet(
    BuildContext context,
    WidgetRef ref,
    AppSetting? settings,
  ) async {
    final targetCtrl = TextEditingController(
      text: settings == null || settings.monthlyTarget <= 0
          ? ''
          : settings.monthlyTarget.toStringAsFixed(0),
    );
    final symbol = settings?.currencySymbol ?? '₹';

    await pushSlideUpPage<void>(
      context,
      Consumer(
        builder: (ctx, ref, _) {
          final period = ref.watch(budgetPeriodProvider);
          final range = ref.watch(activeBudgetRangeProvider);

          Future<void> pickRange() async {
            final now = DateTime.now();
            final picked = await showDateRangePicker(
              context: ctx,
              firstDate: DateTime(2020),
              lastDate: DateTime(2035),
              initialDateRange: DateTimeRange(
                start: period.customStart ?? now,
                end: period.customEnd ?? now.add(const Duration(days: 13)),
              ),
            );
            if (picked != null) {
              ref
                  .read(budgetPeriodProvider.notifier)
                  .setCustomRange(picked.start, picked.end);
            }
          }

          Future<void> saveTarget() async {
            FocusScope.of(ctx).unfocus();
            final raw = targetCtrl.text.trim();
            final value = raw.isEmpty ? 0.0 : double.tryParse(raw);
            if (value == null || value < 0) return;
            await ref.read(appDatabaseProvider).updateMonthlyTarget(value);
            if (ctx.mounted) {
              Navigator.of(ctx).pop();
              showKoinToast(
                context,
                value == 0 ? 'Limit turned off' : 'Budget saved',
              );
            }
          }

          return SlideUpFormScaffold(
            title: 'Budget',
            subtitle: 'Period & limit',
            child: Column(
              children: [
                BudgetPeriodSettingsCard(
                  period: period,
                  range: range,
                  onSelectMode: (m) =>
                      ref.read(budgetPeriodProvider.notifier).setMode(m),
                  onPickCustomRange: pickRange,
                  onToggleAutoRepeat: (v) =>
                      ref.read(budgetPeriodProvider.notifier).setAutoRepeat(v),
                ),
                const SizedBox(height: 14),
                BudgetTargetSettingsCard(
                  symbol: symbol,
                  controller: targetCtrl,
                  onSave: saveTarget,
                ),
              ],
            ),
          );
        },
      ),
    );
    targetCtrl.dispose();
  }

  Future<void> _openCurrencySheet(
    BuildContext context,
    WidgetRef ref,
    AppSetting? settings,
  ) async {
    final symbolCtrl =
        TextEditingController(text: settings?.currencySymbol ?? '₹');
    final codeCtrl = TextEditingController(text: settings?.currencyCode ?? 'INR');

    await pushSlideUpPage<void>(
      context,
      StatefulBuilder(
        builder: (ctx, setModal) => SlideUpFormScaffold(
          title: 'Currency',
          subtitle: 'Pick or type symbol',
          child: CurrencySettingsCard(
            symbolController: symbolCtrl,
            codeController: codeCtrl,
            activeCode: codeCtrl.text.trim().toUpperCase(),
            onSelectPreset: (preset) => setModal(() {
              symbolCtrl.text = preset.symbol;
              codeCtrl.text = preset.code;
            }),
            onSave: () async {
              FocusScope.of(ctx).unfocus();
              final symbol = symbolCtrl.text.trim();
              final code = codeCtrl.text.trim().toUpperCase();
              if (symbol.isEmpty || code.isEmpty) return;
              await ref.read(appDatabaseProvider).updateCurrency(
                    symbol: symbol,
                    code: code,
                  );
              if (ctx.mounted) {
                Navigator.of(ctx).pop();
                showKoinToast(context, 'Currency set to $symbol $code');
              }
            },
          ),
        ),
      ),
    );
    symbolCtrl.dispose();
    codeCtrl.dispose();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.koinTheme;
    final settings = ref.watch(settingsStreamProvider).valueOrNull;
    final period = ref.watch(budgetPeriodProvider);
    final palette = ref.watch(themePaletteProvider);

    final symbol = settings?.currencySymbol ?? '₹';
    final code = settings?.currencyCode ?? 'INR';
    final target = settings?.monthlyTarget ?? 0;
    final budgetSummary = target <= 0
        ? '${period.mode.label} • No limit'
        : '${period.mode.label} • ${formatMoney(target, symbol)}';
    final lockOn = (settings?.appLockEnabled ?? false) &&
        (settings?.appLockPasswordHash?.isNotEmpty ?? false);

    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 6, 18, 130),
      children: [
        _SettingsRow(
          rowKey: const Key('settings_row_appearance'),
          icon: Icons.dark_mode_rounded,
          tint: t.pastelLilac,
          title: 'Appearance',
          value: palette.label,
          onTap: () => _openAppearanceSheet(context, ref),
        ),
        const SizedBox(height: 10),
        _SettingsRow(
          rowKey: const Key('settings_row_budget'),
          icon: Icons.account_balance_wallet_rounded,
          tint: t.pastelBlue,
          title: 'Budget',
          value: budgetSummary,
          onTap: () => _openBudgetSheet(context, ref, settings),
        ),
        const SizedBox(height: 10),
        _SettingsRow(
          rowKey: const Key('settings_row_currency'),
          icon: Icons.currency_exchange_rounded,
          tint: t.pastelOrange,
          title: 'Currency',
          value: '$symbol $code',
          onTap: () => _openCurrencySheet(context, ref, settings),
        ),
        const SizedBox(height: 10),
        _SettingsRow(
          rowKey: const Key('settings_row_security'),
          icon: lockOn ? Icons.lock_rounded : Icons.lock_open_rounded,
          tint: t.pastelMint,
          title: 'App Lock',
          value: lockOn ? 'On' : 'Off',
          onTap: () => _openSecuritySheet(context),
        ),
        const SizedBox(height: 18),
        _SettingsRow(
          rowKey: const Key('settings_row_updates'),
          icon: Icons.system_update_rounded,
          tint: t.surfaceSubtle,
          useTextIconColor: true,
          title: 'Updates',
          value: 'v0.5.0',
          onTap: () => context.go('/updates'),
        ),
      ],
    );
  }
}

class _SettingsRow extends StatelessWidget {
  const _SettingsRow({
    this.rowKey,
    required this.icon,
    required this.tint,
    required this.title,
    required this.value,
    required this.onTap,
    this.useTextIconColor = false,
  });

  final Key? rowKey;
  final IconData icon;
  final Color tint;
  final String title;
  final String value;
  final VoidCallback onTap;
  final bool useTextIconColor;

  @override
  Widget build(BuildContext context) {
    final t = context.koinTheme;
    return GlassCard(
      key: rowKey,
      borderRadius: 24,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      onTap: onTap,
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: tint,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(
              icon,
              size: 20,
              color: useTextIconColor ? t.textPrimary : t.onHero,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Row(
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w800,
                    color: t.textPrimary,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.end,
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                      color: t.textMuted,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 6),
          Icon(Icons.chevron_right_rounded, size: 20, color: t.textMuted),
        ],
      ),
    );
  }
}
