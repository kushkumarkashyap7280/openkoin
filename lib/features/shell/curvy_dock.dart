import 'dart:ui';
import 'package:flutter/material.dart';
import '../../core/theme/openkoin_theme.dart';

class CurvyTrapeziumDock extends StatelessWidget {
  const CurvyTrapeziumDock({
    super.key,
    required this.location,
    required this.onSelectTab,
    required this.onAddTap,
    required this.onMoreTap,
  });

  final String location;
  final ValueChanged<String> onSelectTab;
  final VoidCallback onAddTap;
  final VoidCallback onMoreTap;

  @override
  Widget build(BuildContext context) {
    final t = context.koinTheme;
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    final borderColor = t.isDark
        ? Colors.white.withValues(alpha: 0.12)
        : const Color(0xFF0F172A).withValues(alpha: 0.14);
    final shadowColor = Colors.black.withValues(alpha: t.isDark ? 0.35 : 0.08);
    final isPlanActive = location == '/plan' ||
        location == '/budgets' ||
        location == '/goals' ||
        location == '/bills';

    return Stack(
      clipBehavior: Clip.none,
      alignment: Alignment.topCenter,
      children: [
        CustomPaint(
          painter: _CurvyTrapeziumBorderPainter(
            borderColor: borderColor,
            shadowColor: shadowColor,
            fillColor: t.dockBackground,
          ),
          child: ClipPath(
            clipper: _CurvyTrapeziumClipper(),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
              child: Container(
                width: double.infinity,
                padding: EdgeInsets.fromLTRB(26, 10, 26, bottomInset + 8),
                color: Colors.transparent,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _DockItem(
                      icon: Icons.home_rounded,
                      label: 'Home',
                      active: location == '/',
                      onTap: () => onSelectTab('/'),
                    ),
                    _DockItem(
                      icon: Icons.pie_chart_outline_rounded,
                      label: 'Plan',
                      active: isPlanActive,
                      onTap: () => onSelectTab('/plan'),
                    ),
                    const SizedBox(width: 56),
                    _DockItem(
                      icon: Icons.people_outline_rounded,
                      label: 'People',
                      active: location == '/people',
                      onTap: () => onSelectTab('/people'),
                    ),
                    _DockItem(
                      icon: Icons.grid_view_rounded,
                      label: 'More',
                      active: false,
                      onTap: onMoreTap,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        Positioned(
          top: -18,
          child: GestureDetector(
            onTap: onAddTap,
            child: Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: t.inkStrong,
                border: Border.all(
                  color: t.isDark ? const Color(0xFF131924) : Colors.white,
                  width: 3,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: t.isDark ? 0.42 : 0.22),
                    blurRadius: 16,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Icon(Icons.add_rounded, color: t.onInk, size: 28),
            ),
          ),
        ),
      ],
    );
  }
}

Path _buildCurvyDockPath(Size size) {
  final w = size.width;
  final h = size.height;
  const inset = 22.0;
  const curve = 28.0;

  return Path()
    ..moveTo(0, h)
    ..lineTo(0, h - 18)
    ..cubicTo(2, h * 0.34, inset * 0.45, 0, inset + curve, 0)
    ..lineTo(w - inset - curve, 0)
    ..cubicTo(w - inset * 0.45, 0, w - 2, h * 0.34, w, h - 18)
    ..lineTo(w, h)
    ..close();
}

class _CurvyTrapeziumClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) => _buildCurvyDockPath(size);

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}

class _CurvyTrapeziumBorderPainter extends CustomPainter {
  const _CurvyTrapeziumBorderPainter({
    required this.borderColor,
    required this.shadowColor,
    required this.fillColor,
  });

  final Color borderColor;
  final Color shadowColor;
  final Color fillColor;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    const inset = 22.0;
    const curve = 28.0;

    canvas.drawPath(
      _buildCurvyDockPath(size).shift(const Offset(0, -3)),
      Paint()
        ..color = shadowColor
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12),
    );
    canvas.drawPath(_buildCurvyDockPath(size), Paint()..color = fillColor);

    final borderPath = Path()
      ..moveTo(0, h - 18)
      ..cubicTo(2, h * 0.34, inset * 0.45, 0, inset + curve, 0)
      ..lineTo(w - inset - curve, 0)
      ..cubicTo(w - inset * 0.45, 0, w - 2, h * 0.34, w, h - 18);

    canvas.drawPath(
      borderPath,
      Paint()
        ..color = borderColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6,
    );
  }

  @override
  bool shouldRepaint(covariant _CurvyTrapeziumBorderPainter old) =>
      old.borderColor != borderColor ||
      old.shadowColor != shadowColor ||
      old.fillColor != fillColor;
}

class _DockItem extends StatelessWidget {
  const _DockItem({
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
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 22,
              color: active ? t.accent : t.textMuted.withValues(alpha: 0.72),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                color: active ? t.accent : t.textMuted,
              ),
            ),
            const SizedBox(height: 3),
            AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              width: active ? 5 : 0,
              height: 5,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: active ? t.accent : Colors.transparent,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
