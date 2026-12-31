import 'package:flutter/material.dart';
import '../../core/theme/openkoin_theme.dart';
import '../../shared/widgets/openkoin_logo.dart';

/// Theme-aware sidebar drawer matching OpenKoin's light and obsidian dark modes.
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
    final t = context.koinTheme;
    return Drawer(
      backgroundColor: Colors.transparent,
      elevation: 0,
      width: MediaQuery.sizeOf(context).width * 0.80,
      child: ClipRRect(
        borderRadius: const BorderRadius.horizontal(left: Radius.circular(32)),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: t.drawerBackground,
            border: Border(
              left: BorderSide(color: t.glassBorder, width: 1),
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
                      Row(
                        children: [
                          const OpenKoinLogo(size: 38),
                          const SizedBox(width: 10),
                          Text(
                            'OpenKoin',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                              color: t.textPrimary,
                            ),
                          ),
                        ],
                      ),
                      GestureDetector(
                        onTap: () => Navigator.of(context).pop(),
                        child: Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: t.surfaceSubtle,
                          ),
                          child: Icon(
                            Icons.close_rounded,
                            size: 19,
                            color: t.textPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  Expanded(
                    child: ListView(
                      padding: EdgeInsets.zero,
                      children: [
                        const _DrawerSectionLabel('MORE'),
                        _DrawerTile(
                          icon: Icons.receipt_long_rounded,
                          label: 'Transactions',
                          active: currentLocation == '/transactions',
                          onTap: () => onNavigate('/transactions'),
                        ),
                        _DrawerTile(
                          icon: Icons.bar_chart_rounded,
                          label: 'Summary',
                          active: currentLocation == '/stats',
                          onTap: () => onNavigate('/stats'),
                        ),
                        _DrawerTile(
                          icon: Icons.attach_file_rounded,
                          label: 'Receipts',
                          active: currentLocation == '/vault',
                          onTap: () => onNavigate('/vault'),
                        ),
                        _DrawerTile(
                          icon: Icons.archive_rounded,
                          label: 'Backup',
                          active: currentLocation == '/data' ||
                              currentLocation == '/backup' ||
                              currentLocation == '/excel',
                          onTap: () => onNavigate('/data'),
                        ),
                        const SizedBox(height: 16),
                        Divider(color: t.glassBorder),
                        const SizedBox(height: 12),
                        const _DrawerSectionLabel('APP'),
                        _DrawerTile(
                          icon: Icons.tune_rounded,
                          label: 'Settings',
                          active: currentLocation == '/settings' ||
                              currentLocation == '/updates',
                          onTap: () => onNavigate('/settings'),
                        ),
                      ],
                    ),
                  ),
                  Divider(color: t.glassBorder),
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Center(
                      child: Text(
                        'v0.5.0',
                        style: TextStyle(
                          fontSize: 11.5,
                          color: t.textMuted,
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
    final t = context.koinTheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.9,
          color: t.textMuted,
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
    final t = context.koinTheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Material(
        color: active ? t.inkStrong : Colors.transparent,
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
                  color: active ? t.onInk : t.textPrimary,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    label,
                    style: TextStyle(
                      fontSize: 14.5,
                      fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                      color: active ? t.onInk : t.textPrimary,
                    ),
                  ),
                ),
                Icon(
                  Icons.chevron_right_rounded,
                  size: 18,
                  color: active
                      ? t.onInk.withValues(alpha: 0.72)
                      : t.textMuted,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
