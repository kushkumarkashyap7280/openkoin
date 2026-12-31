import 'dart:ui';
import 'package:flutter/material.dart';
import '../../core/theme/openkoin_theme.dart';

/// Ambient blurred color orbs behind frosted Apple-style liquid glass surfaces.
class AmbientGlassBackdrop extends StatelessWidget {
  const AmbientGlassBackdrop({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final t = context.koinTheme;
    return DecoratedBox(
      decoration: BoxDecoration(gradient: t.backgroundGradient),
      child: Stack(
        fit: StackFit.expand,
        children: [
          Positioned(
            top: -80,
            left: -70,
            child: _GlowOrb(size: 260, color: t.orbPrimary),
          ),
          Positioned(
            top: 210,
            right: -100,
            child: _GlowOrb(size: 280, color: t.orbSecondary),
          ),
          Positioned(
            bottom: 30,
            left: -80,
            child: _GlowOrb(size: 240, color: t.orbTertiary),
          ),
          child,
        ],
      ),
    );
  }
}

class _GlowOrb extends StatelessWidget {
  const _GlowOrb({required this.size, required this.color});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: ImageFiltered(
        imageFilter: ImageFilter.blur(sigmaX: 56, sigmaY: 56),
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: color,
          ),
        ),
      ),
    );
  }
}

/// Apple-like Liquid Glass card with deep frosted blur, subtle inner sheen,
/// crisp specular border, and soft depth shadow.
class GlassCard extends StatelessWidget {
  const GlassCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(20),
    this.borderRadius = 28,
    this.strong = false,
    this.gradient,
    this.onTap,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double borderRadius;
  final bool strong;
  final Gradient? gradient;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.koinTheme;
    final isLight = t.brightness == Brightness.light;
    final radius = BorderRadius.circular(borderRadius);

    // Subtle specular sheen gradient (brighter top edge -> softer bottom edge).
    final sheenGradient = gradient ??
        LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: isLight
              ? [
                  Colors.white.withValues(alpha: strong ? 0.88 : 0.72),
                  Colors.white.withValues(alpha: strong ? 0.66 : 0.48),
                ]
              : [
                  Colors.white.withValues(alpha: strong ? 0.11 : 0.075),
                  Colors.white.withValues(alpha: strong ? 0.05 : 0.025),
                ],
        );

    final borderColor = isLight
        ? Colors.white.withValues(alpha: 0.92)
        : Colors.white.withValues(alpha: strong ? 0.20 : 0.13);

    final card = DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isLight ? 0.07 : 0.26),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: sheenGradient,
              borderRadius: radius,
              border: Border.all(color: borderColor, width: 1.1),
            ),
            child: Padding(padding: padding, child: child),
          ),
        ),
      ),
    );

    if (onTap == null) return card;
    return Material(
      color: Colors.transparent,
      borderRadius: radius,
      child: InkWell(
        borderRadius: radius,
        onTap: onTap,
        child: card,
      ),
    );
  }
}
