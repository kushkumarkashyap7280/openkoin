import 'package:flutter/material.dart';
import '../../shared/widgets/openkoin_logo.dart';

/// Simple, calm warm-white sidebar drawer that pairs smoothly with every pastel page.
class OpenKoinDrawer extends StatelessWidget {
  const OpenKoinDrawer({
    super.key,
    required this.currentLocation,
    required this.onNavigate,
  });

  final String currentLocation;
  final ValueChanged<String> onNavigate;

  @override
  Widget build(BuildContext context) {
    return Drawer(
      backgroundColor: Colors.transparent,
      elevation: 0,
      width: MediaQuery.sizeOf(context).width * 0.80,
      child: ClipRRect(
        borderRadius: const BorderRadius.horizontal(left: Radius.circular(32)),
        child: DecoratedBox(
          decoration: const BoxDecoration(
            color: Color(0xFFFAFBFD),
            border: Border(
              left: BorderSide(color: Color(0xFFE5E9F0), width: 1),
            ),
          ),
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Row(
                        children: [
                          OpenKoinLogo(size: 38),
                          SizedBox(width: 10),
                          Text(
                            'OpenKoin',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF0F1115),
                            ),
                          ),
                        ],
                      ),
                      GestureDetector(
                        onTap: () => Navigator.of(context).pop(),
                        child: Container(
                          width: 38,
                          height: 38,
                          decoration: const BoxDecoration(
                            shape: BoxShape.circle,
                            color: Color(0xFFF1F3F8),
                          ),
                          child: const Icon(Icons.close_rounded, size: 19),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  Expanded(
                    child: ListView(
                      padding: EdgeInsets.zero,
                      children: [
                        const _DrawerSectionLabel('TOOLS'),
                        _DrawerTile(
                          icon: Icons.receipt_long_rounded,
                          label: 'All Transactions',
                          active: currentLocation == '/transactions',
                          onTap: () => onNavigate('/transactions'),
                        ),
                        _DrawerTile(
                          icon: Icons.bar_chart_rounded,
                          label: 'Spending Insights (Stats)',
                          active: currentLocation == '/stats',
                          onTap: () => onNavigate('/stats'),
                        ),
                        _DrawerTile(
                          icon: Icons.repeat_rounded,
                          label: 'Recurring Bills',
                          active: currentLocation == '/bills',
                          onTap: () => onNavigate('/bills'),
                        ),
                        _DrawerTile(
                          icon: Icons.flag_rounded,
                          label: 'Savings Goals',
                          active: currentLocation == '/goals',
                          onTap: () => onNavigate('/goals'),
                        ),
                        _DrawerTile(
                          icon: Icons.attach_file_rounded,
                          label: 'Receipt Vault',
                          active: currentLocation == '/vault',
                          onTap: () => onNavigate('/vault'),
                        ),
                        _DrawerTile(
                          icon: Icons.table_chart_rounded,
                          label: 'Excel Import / Export',
                          active: currentLocation == '/excel',
                          onTap: () => onNavigate('/excel'),
                        ),
                        _DrawerTile(
                          icon: Icons.archive_rounded,
                          label: 'Offline Backup',
                          active: currentLocation == '/backup',
                          onTap: () => onNavigate('/backup'),
                        ),
                        const SizedBox(height: 16),
                        const Divider(color: Color(0xFFE8ECF2)),
                        const SizedBox(height: 12),
                        const _DrawerSectionLabel('APP'),
                        _DrawerTile(
                          icon: Icons.tune_rounded,
                          label: 'Settings & App Lock',
                          active: currentLocation == '/settings',
                          onTap: () => onNavigate('/settings'),
                        ),
                        _DrawerTile(
                          icon: Icons.system_update_rounded,
                          label: 'App Updates',
                          active: currentLocation == '/updates',
                          onTap: () => onNavigate('/updates'),
                        ),
                      ],
                    ),
                  ),
                  const Divider(color: Color(0xFFE8ECF2)),
                  const Padding(
                    padding: EdgeInsets.only(top: 6),
                    child: Center(
                      child: Text(
                        'v0.0.1 (Build 1)  •  100% Offline',
                        style: TextStyle(
                          fontSize: 11.5,
                          color: Color(0xFF6B7280),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _DrawerSectionLabel extends StatelessWidget {
  const _DrawerSectionLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.9,
          color: Color(0xFF8A93A5),
        ),
      ),
    );
  }
}

class _DrawerTile extends StatelessWidget {
  const _DrawerTile({
    required this.icon,
    required this.label,
    required this.active,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Material(
        color: active ? const Color(0xFF0F1115) : Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
            child: Row(
              children: [
                Icon(
                  icon,
                  size: 21,
                  color: active ? Colors.white : const Color(0xFF374151),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    label,
                    style: TextStyle(
                      fontSize: 14.5,
                      fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                      color: active ? Colors.white : const Color(0xFF1F2937),
                    ),
                  ),
                ),
                Icon(
                  Icons.chevron_right_rounded,
                  size: 18,
                  color: active
                      ? Colors.white.withValues(alpha: 0.72)
                      : const Color(0xFF9CA3AF),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
