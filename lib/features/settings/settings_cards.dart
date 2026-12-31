import 'package:flutter/material.dart';
import '../../core/currency/currency_presets.dart';
import '../../core/theme/openkoin_theme.dart';
import '../../domain/budget_period.dart';

class BudgetPeriodSettingsCard extends StatelessWidget {
  const BudgetPeriodSettingsCard({
    super.key,
    required this.period,
    required this.range,
    required this.onSelectMode,
    required this.onPickCustomRange,
    required this.onToggleAutoRepeat,
  });

  final BudgetPeriodConfig period;
  final ActiveBudgetRange range;
  final ValueChanged<BudgetPeriodMode> onSelectMode;
  final VoidCallback onPickCustomRange;
  final ValueChanged<bool> onToggleAutoRepeat;

  @override
  Widget build(BuildContext context) {
    final t = context.koinTheme;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: t.pastelBlue,
        borderRadius: BorderRadius.circular(28),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Budget Period',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: t.onHero,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Active window: ${range.label} (${range.daysLeft(DateTime.now())}d left)',
            style: TextStyle(
              fontSize: 12.5,
              color: t.onHero.withValues(alpha: 0.78),
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: BudgetPeriodMode.values.map((m) {
              final selected = period.mode == m;
              return Expanded(
                child: Padding(
                  padding: EdgeInsets.only(
                    right: m == BudgetPeriodMode.custom ? 0 : 5,
                  ),
                  child: GestureDetector(
                    onTap: () => onSelectMode(m),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 160),
                      padding: const EdgeInsets.symmetric(vertical: 11),
                      decoration: BoxDecoration(
                        color: selected
                            ? t.inkStrong
                            : Colors.white.withValues(alpha: 0.48),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Center(
                        child: Text(
                          m.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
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
          if (period.mode == BudgetPeriodMode.custom) ...[
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: t.inkStrong,
                  foregroundColor: t.onInk,
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  shape: const StadiumBorder(),
                ),
                onPressed: onPickCustomRange,
                icon: const Icon(Icons.date_range_rounded, size: 17),
                label: Text(
                  'Change Dates • ${range.label}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
            const SizedBox(height: 4),
            Material(
              color: Colors.transparent,
              child: SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(
                  'Auto-repeat this range',
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: t.onHero,
                  ),
                ),
                value: period.autoRepeat,
                onChanged: onToggleAutoRepeat,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class BudgetTargetSettingsCard extends StatelessWidget {
  const BudgetTargetSettingsCard({
    super.key,
    required this.symbol,
    required this.controller,
    required this.onSave,
  });

  final String symbol;
  final TextEditingController controller;
  final VoidCallback onSave;

  @override
  Widget build(BuildContext context) {
    final t = context.koinTheme;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: t.pastelOrange,
        borderRadius: BorderRadius.circular(28),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Budget Target Amount',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: t.onHero,
            ),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: controller,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: t.onHero,
            ),
            decoration: InputDecoration(
              prefixText: '$symbol ',
              prefixStyle: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: t.onHero,
              ),
              filled: true,
              fillColor: Colors.white.withValues(alpha: 0.45),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(18),
                borderSide: BorderSide.none,
              ),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: t.inkStrong,
                foregroundColor: t.onInk,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: const StadiumBorder(),
              ),
              onPressed: onSave,
              child: const Text('Save Target'),
            ),
          ),
        ],
      ),
    );
  }
}

class CurrencySettingsCard extends StatelessWidget {
  const CurrencySettingsCard({
    super.key,
    required this.symbolController,
    required this.codeController,
    required this.activeCode,
    required this.onSelectPreset,
    required this.onSave,
  });

  final TextEditingController symbolController;
  final TextEditingController codeController;
  final String activeCode;
  final ValueChanged<CurrencyPreset> onSelectPreset;
  final VoidCallback onSave;

  @override
  Widget build(BuildContext context) {
    final t = context.koinTheme;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: t.pastelLilac,
        borderRadius: BorderRadius.circular(28),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Currency (Pick or Type)',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: t.onHero,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Display label only — zero exchange-rate API calls.',
            style: TextStyle(
              fontSize: 12,
              color: t.onHero.withValues(alpha: 0.78),
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: kCurrencyPresets.map((preset) {
              final label = preset.symbol == preset.code
                  ? preset.code
                  : '${preset.symbol} ${preset.code}';
              final selected = activeCode == preset.code;
              return GestureDetector(
                onTap: () => onSelectPreset(preset),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 9,
                  ),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(999),
                    color: selected
                        ? t.inkStrong
                        : Colors.white.withValues(alpha: 0.50),
                  ),
                  child: Text(
                    label,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: selected ? t.onInk : t.onHero,
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: symbolController,
                  style: TextStyle(
                    color: t.onHero,
                    fontWeight: FontWeight.w700,
                  ),
                  decoration: InputDecoration(
                    labelText: 'Symbol',
                    filled: true,
                    fillColor: Colors.white.withValues(alpha: 0.45),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(18),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextField(
                  controller: codeController,
                  textCapitalization: TextCapitalization.characters,
                  style: TextStyle(
                    color: t.onHero,
                    fontWeight: FontWeight.w700,
                  ),
                  decoration: InputDecoration(
                    labelText: 'Code',
                    filled: true,
                    fillColor: Colors.white.withValues(alpha: 0.45),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(18),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: t.inkStrong,
                foregroundColor: t.onInk,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: const StadiumBorder(),
              ),
              onPressed: onSave,
              child: const Text('Save Currency'),
            ),
          ),
        ],
      ),
    );
  }
}
