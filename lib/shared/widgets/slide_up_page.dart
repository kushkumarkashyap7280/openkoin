import 'package:flutter/material.dart';
import '../../core/theme/openkoin_theme.dart';

/// Calm theme-aware full-screen scaffold for slide-up Add/Edit forms.
Future<T?> pushSlideUpPage<T>(BuildContext context, Widget page) {
  return Navigator.of(context, rootNavigator: true).push<T>(
    PageRouteBuilder<T>(
      transitionDuration: const Duration(milliseconds: 300),
      reverseTransitionDuration: const Duration(milliseconds: 240),
      pageBuilder: (context, animation, secondaryAnimation) => page,
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        final curved = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutCubic,
          reverseCurve: Curves.easeInCubic,
        );
        return SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0, 1),
            end: Offset.zero,
          ).animate(curved),
          child: child,
        );
      },
    ),
  );
}

/// Shared clean full-screen scaffold for slide-up Add/Edit forms.
class SlideUpFormScaffold extends StatelessWidget {
  const SlideUpFormScaffold({
    super.key,
    required this.title,
    this.subtitle,
    required this.child,
    this.bottomBar,
  });

  final String title;
  final String? subtitle;
  final Widget child;
  final Widget? bottomBar;

  @override
  Widget build(BuildContext context) {
    final t = context.koinTheme;
    return Scaffold(
      backgroundColor: t.sheetBackground,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 12, 18, 12),
              child: Row(
                children: [
                  GestureDetector(
                    onTap: () => Navigator.of(context).pop(),
                    child: Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: t.glassStrong,
                        border: Border.all(color: t.glassBorder),
                      ),
                      child: Icon(
                        Icons.close_rounded,
                        size: 22,
                        color: t.textPrimary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                            color: t.textPrimary,
                            letterSpacing: -0.4,
                          ),
                        ),
                        if (subtitle != null)
                          Text(
                            subtitle!,
                            style: TextStyle(
                              fontSize: 12,
                              color: t.textMuted,
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(18, 6, 18, 24),
                child: child,
              ),
            ),
            if (bottomBar != null)
              Container(
                padding: const EdgeInsets.fromLTRB(18, 10, 18, 16),
                decoration: BoxDecoration(
                  color: t.glassStrong,
                  border: Border(
                    top: BorderSide(color: t.glassBorder),
                  ),
                ),
                child: bottomBar,
              ),
          ],
        ),
      ),
    );
  }
}
