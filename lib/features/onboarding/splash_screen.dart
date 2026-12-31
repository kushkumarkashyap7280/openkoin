import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../shared/widgets/openkoin_logo.dart';

/// Animated Mint-pastel splash screen matching Concept 4 (Pastel Pocket Card).
class OpenKoinSplashScreen extends StatelessWidget {
  const OpenKoinSplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
        statusBarBrightness: Brightness.light,
        systemNavigationBarColor: Color(0xFFA2ECC8),
        systemNavigationBarIconBrightness: Brightness.dark,
      ),
      child: Scaffold(
        backgroundColor: const Color(0xFFA2ECC8),
        body: Center(
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: 0.0, end: 1.0),
            duration: const Duration(milliseconds: 900),
            curve: Curves.easeOutCubic,
            builder: (context, p, _) => Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Transform.scale(
                  scale: 0.85 + (0.15 * Curves.easeOutBack.transform(p)),
                  child: OpenKoinLogo(
                    size: 112,
                    progress: p,
                    showTile: false,
                  ),
                ),
                const SizedBox(height: 16),
                Opacity(
                  opacity: ((p - 0.25) / 0.75).clamp(0.0, 1.0),
                  child: const Column(
                    children: [
                      Text(
                        'OpenKoin',
                        style: TextStyle(
                          fontSize: 32,
                          fontWeight: FontWeight.w900,
                          letterSpacing: -0.8,
                          color: Color(0xFF0F1115),
                        ),
                      ),
                      SizedBox(height: 4),
                      Text(
                        'Your pocket, calmer',
                        style: TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w600,
                          color: Color(0xB80F1115),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
