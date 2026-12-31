import 'package:flutter/material.dart';
import '../../core/currency/currency_presets.dart';
import '../../core/theme/openkoin_theme.dart';
import '../../domain/amount_calculator.dart';

class QuickAddTypeToggle extends StatelessWidget {
  const QuickAddTypeToggle({
    super.key,
    required this.type,
    required this.onChanged,
  });

  final String type;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _TypePill(
            label: 'Spent',
            icon: Icons.north_east_rounded,
            selected: type == 'expense',
            activeColor: const Color(0xFFE11D48),
            onTap: () => onChanged('expense'),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _TypePill(
            label: 'Got Money',
            icon: Icons.south_west_rounded,
            selected: type == 'income',
            activeColor: const Color(0xFF059669),
            onTap: () => onChanged('income'),
          ),
        ),
      ],
    );
  }
}

class QuickAddAmountHero extends StatelessWidget {
  const QuickAddAmountHero({
    super.key,
    required this.type,
    required this.symbol,
    required this.dateLabel,
    required this.isEdit,
    required this.controller,
    required this.evaluated,
    required this.onPickDate,
    required this.onChanged,
    required this.onQuickAdd,
  });

  final String type;
  final String symbol;
  final String dateLabel;
  final bool isEdit;
  final TextEditingController controller;
  final double? evaluated;
  final VoidCallback onPickDate;
  final VoidCallback onChanged;
  final ValueChanged<int> onQuickAdd;

  @override
  Widget build(BuildContext context) {
    final t = context.koinTheme;
    final isIncome = type == 'income';

    return Container(
      padding: const EdgeInsets.fromLTRB(18, 16, 14, 14),
      decoration: BoxDecoration(
        color: t.isDark
            ? (isIncome ? t.pastelMint : const Color(0xFFF497A6))
            : (isIncome
                ? t.pastelMint.withValues(alpha: 0.55)
                : const Color(0xFFFFE4E6).withValues(alpha: 0.72)),
        borderRadius: BorderRadius.circular(26),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                isIncome ? 'Amount Got' : 'Amount Spent',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: t.onHero.withValues(alpha: 0.78),
                ),
              ),
              GestureDetector(
                onTap: onPickDate,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.85),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.calendar_today_rounded,
                        size: 13,
                        color: t.onHero,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        dateLabel,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: t.onHero,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Text(
                symbol,
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w900,
                  color: isIncome
                      ? const Color(0xFF059669)
                      : const Color(0xFFE11D48),
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: TextField(
                  controller: controller,
                  autofocus: !isEdit,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  onChanged: (_) => onChanged(),
                  style: TextStyle(
                    fontSize: 34,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -0.8,
                    color: t.onHero,
                  ),
                  decoration: InputDecoration(
                    hintText: '0',
                    hintStyle: TextStyle(
                      fontSize: 30,
                      fontWeight: FontWeight.w700,
                      color: t.onHero.withValues(alpha: 0.30),
                    ),
                    border: InputBorder.none,
                    isDense: true,
                    contentPadding: EdgeInsets.zero,
                  ),
                ),
              ),
            ],
          ),
          if (evaluated != null &&
              controller.text.contains(RegExp(r'[+\-*/]')))
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                '= ${formatMoney(evaluated!, symbol)}',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: t.onHero.withValues(alpha: 0.8),
                ),
              ),
            ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [20, 50, 100, 200, 500, 1000].map((quickVal) {
              return GestureDetector(
                onTap: () => onQuickAdd(quickVal),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.85),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    '+$quickVal',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: t.onHero,
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}

/// Payment mode row prioritizing Cash and UPI with clear icons.
class QuickAddPaymentModes extends StatelessWidget {
  const QuickAddPaymentModes({
    super.key,
    required this.selected,
    required this.onSelect,
  });

  final String selected;
  final ValueChanged<String> onSelect;

  static const _modes = [
    ('Cash', Icons.payments_outlined),
    ('UPI', Icons.qr_code_rounded),
    ('Card', Icons.credit_card_rounded),
    ('Bank', Icons.account_balance_rounded),
  ];

  @override
  Widget build(BuildContext context) {
    final t = context.koinTheme;
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: _modes.map((entry) {
        final active = entry.$1 == selected;
        return GestureDetector(
          onTap: () => onSelect(entry.$1),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(999),
              color: active ? t.inkStrong : t.glassStrong,
              border: Border.all(
                color: active ? Colors.transparent : t.glassBorder,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  entry.$2,
                  size: 16,
                  color: active ? t.onInk : t.textPrimary,
                ),
                const SizedBox(width: 6),
                Text(
                  entry.$1,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: active ? t.onInk : t.textPrimary,
                  ),
                ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }
}

/// Reusable ink-black selectable pill group for categories and income sources.
class QuickAddPillWrap<T> extends StatelessWidget {
  const QuickAddPillWrap({
    super.key,
    required this.items,
    required this.labelOf,
    required this.isSelected,
    required this.onSelect,
    this.horizontalPadding = 14,
  });

  final List<T> items;
  final String Function(T item) labelOf;
  final bool Function(T item) isSelected;
  final ValueChanged<T> onSelect;
  final double horizontalPadding;

  @override
  Widget build(BuildContext context) {
    final t = context.koinTheme;
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: items.map((item) {
        final selected = isSelected(item);
        return GestureDetector(
          onTap: () => onSelect(item),
          child: Container(
            padding: EdgeInsets.symmetric(
              horizontal: horizontalPadding,
              vertical: 9,
            ),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(999),
              color: selected ? t.inkStrong : t.glassStrong,
              border: Border.all(
                color: selected ? Colors.transparent : t.glassBorder,
              ),
            ),
            child: Text(
              labelOf(item),
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: selected ? t.onInk : t.textPrimary,
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}

/// Helper to increment a controller's evaluated expression by [delta].
void addQuickAmountToController(TextEditingController controller, int delta) {
  final current = evaluateAmountExpression(controller.text) ?? 0;
  final next = current + delta;
  controller.text = next.toStringAsFixed(next % 1 == 0 ? 0 : 2);
  controller.selection = TextSelection.fromPosition(
    TextPosition(offset: controller.text.length),
  );
}

class _TypePill extends StatelessWidget {
  const _TypePill({
    required this.label,
    required this.icon,
    required this.selected,
    required this.activeColor,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final Color activeColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.koinTheme;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: selected ? activeColor : t.glassStrong,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: selected ? Colors.transparent : t.glassBorder,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 16,
              color: selected ? Colors.white : t.textPrimary,
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w800,
                color: selected ? Colors.white : t.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
