import 'package:flutter/material.dart';
import '../../core/theme/openkoin_theme.dart';
import '../bills/recurring_bills_screen.dart';
import '../budgets/budgets_screen.dart';
import '../goals/goals_screen.dart';

/// Unified planning screen combining monthly Budgets, Savings Goals, and Fixed Bills.
class PlanScreen extends StatefulWidget {
  const PlanScreen({
    super.key,
    this.initialTab = 0,
  });

  final int initialTab;

  @override
  State<PlanScreen> createState() => _PlanScreenState();
}

class _PlanScreenState extends State<PlanScreen> {
  late int _selectedTab = widget.initialTab.clamp(0, 2);

  @override
  void didUpdateWidget(covariant PlanScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialTab != widget.initialTab) {
      _selectedTab = widget.initialTab.clamp(0, 2);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 2, 18, 10),
          child: Row(
            children: [
              _PlanPill(
                label: 'Budgets',
                icon: Icons.pie_chart_outline_rounded,
                active: _selectedTab == 0,
                onTap: () => setState(() => _selectedTab = 0),
              ),
              const SizedBox(width: 8),
              _PlanPill(
                label: 'Goals',
                icon: Icons.flag_outlined,
                active: _selectedTab == 1,
                onTap: () => setState(() => _selectedTab = 1),
              ),
              const SizedBox(width: 8),
              _PlanPill(
                label: 'Bills',
                icon: Icons.repeat_rounded,
                active: _selectedTab == 2,
                onTap: () => setState(() => _selectedTab = 2),
              ),
            ],
          ),
        ),
        Expanded(
          child: IndexedStack(
            index: _selectedTab,
            children: const [
              BudgetsScreen(),
              GoalsScreen(),
              RecurringBillsScreen(),
            ],
          ),
        ),
      ],
    );
  }
}

class _PlanPill extends StatelessWidget {
  const _PlanPill({
    required this.label,
    required this.icon,
    required this.active,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.koinTheme;
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: active ? t.inkStrong : Colors.white,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: active
                  ? t.inkStrong
                  : const Color(0xFF0F172A).withValues(alpha: 0.10),
            ),
            boxShadow: active
                ? [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.12),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ]
                : null,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 16,
                color: active ? t.onInk : t.textPrimary,
              ),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: active ? t.onInk : t.textPrimary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
