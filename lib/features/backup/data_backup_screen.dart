import 'package:flutter/material.dart';
import '../../core/theme/openkoin_theme.dart';
import '../excel/excel_screen.dart';
import 'backup_screen.dart';

/// Unified data portability screen combining full `.zip` backups and `.xlsx` Excel sync.
class DataBackupScreen extends StatefulWidget {
  const DataBackupScreen({
    super.key,
    this.initialTab = 0,
  });

  final int initialTab;

  @override
  State<DataBackupScreen> createState() => _DataBackupScreenState();
}

class _DataBackupScreenState extends State<DataBackupScreen> {
  late int _selectedTab = widget.initialTab.clamp(0, 1);

  @override
  void didUpdateWidget(covariant DataBackupScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialTab != widget.initialTab) {
      _selectedTab = widget.initialTab.clamp(0, 1);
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
              _DataPill(
                label: 'Backup (.zip)',
                icon: Icons.archive_outlined,
                active: _selectedTab == 0,
                onTap: () => setState(() => _selectedTab = 0),
              ),
              const SizedBox(width: 8),
              _DataPill(
                label: 'Excel (.xlsx)',
                icon: Icons.table_chart_outlined,
                active: _selectedTab == 1,
                onTap: () => setState(() => _selectedTab = 1),
              ),
            ],
          ),
        ),
        Expanded(
          child: IndexedStack(
            index: _selectedTab,
            children: const [
              BackupScreen(),
              ExcelScreen(),
            ],
          ),
        ),
      ],
    );
  }
}

class _DataPill extends StatelessWidget {
  const _DataPill({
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
