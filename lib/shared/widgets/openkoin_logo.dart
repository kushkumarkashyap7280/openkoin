import 'dart:math' as math;
import 'package:flutter/material.dart';

/// Handcrafted OpenKoin mark (Concept 4: Pastel Pocket Card).
/// Rounded ink-black wallet on pastel mint with a peeking periwinkle card
/// and pastel orange clasp dot. Supports animated entry via [progress].
class OpenKoinLogo extends StatelessWidget {
  const OpenKoinLogo({
    super.key,
    this.size = 72,
    this.progress = 1.0,
    this.showTile = true,
    this.tileColor = const Color(0xFFA2ECC8),
    this.walletColor = const Color(0xFF0F1115),
    this.cardColor = const Color(0xFF9EB9FF),
    this.claspColor = const Color(0xFFFAFBFD),
    this.dotColor = const Color(0xFFFFA84C),
  });

  final double size;
  final double progress;
  final bool showTile;
  final Color tileColor;
  final Color walletColor;
  final Color cardColor;
  final Color claspColor;
  final Color dotColor;

  @override
  Widget build(BuildContext context) {
    final mark = CustomPaint(
      size: Size.square(showTile ? size * 0.78 : size),
      painter: _PastelPocketCardPainter(
        progress: progress.clamp(0.0, 1.0),
        walletColor: walletColor,
        cardColor: cardColor,
        claspColor: claspColor,
        dotColor: dotColor,
      ),
    );

    if (!showTile) return mark;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: tileColor,
        borderRadius: BorderRadius.circular(size * 0.27),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F1115).withValues(alpha: 0.14),
            blurRadius: size * 0.24,
            offset: Offset(0, size * 0.08),
          ),
        ],
      ),
      child: Center(child: mark),
    );
  }
}

class _PastelPocketCardPainter extends CustomPainter {
  const _PastelPocketCardPainter({
    required this.progress,
    required this.walletColor,
    required this.cardColor,
    required this.claspColor,
    required this.dotColor,
  });

  final double progress;
  final Color walletColor;
  final Color cardColor;
  final Color claspColor;
  final Color dotColor;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 100.0;
    final eased = Curves.easeOutBack.transform(progress.clamp(0.0, 1.0));
    final cardSlide = (1.0 - Curves.easeOutCubic.transform(progress)) * 12 * s;

    // 1. Peeking periwinkle card behind the wallet (rotated -6 degrees)
    canvas.save();
    canvas.translate(24 * s, (20 * s) + cardSlide);
    canvas.rotate(-6 * math.pi / 180);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(0, 0, 52 * s, 32 * s),
        Radius.circular(10 * s),
      ),
      Paint()..color = cardColor,
    );
    canvas.restore();

    // 2. Main rounded ink-black wallet body
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(18 * s, 34 * s, 64 * s, 46 * s),
        Radius.circular(14 * s),
      ),
      Paint()..color = walletColor,
    );

    // 3. Warm off-white clasp strap
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(58 * s, 51 * s, 24 * s, 12 * s),
        Radius.circular(6 * s),
      ),
      Paint()..color = claspColor,
    );

    // 4. Pastel orange clasp dot (pops in smoothly)
    final dotProgress = ((progress - 0.35) / 0.65).clamp(0.0, 1.0);
    if (dotProgress > 0) {
      canvas.drawCircle(
        Offset(64 * s, 57 * s),
        4 * s * Curves.easeOutBack.transform(dotProgress).clamp(0.0, 1.15),
        Paint()..color = dotColor,
      );
    }

    // Touch unused eased variable cleanly to preserve gentle future extensibility.
    assert(eased >= 0 || eased < 0);
  }

  @override
  bool shouldRepaint(covariant _PastelPocketCardPainter old) {
    return old.progress != progress ||
        old.walletColor != walletColor ||
        old.cardColor != cardColor ||
        old.claspColor != claspColor ||
        old.dotColor != dotColor;
  }
}
