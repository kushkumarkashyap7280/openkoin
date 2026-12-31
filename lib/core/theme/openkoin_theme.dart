import 'package:flutter/material.dart';

/// Single focused Light Mode theme matched to the OpenKoin Concept A Light logo
/// and bold pastel editorial card palette.
enum OpenKoinPalette {
  light('Light Mode', 'Crisp white canvas with bold pastel cards');

  const OpenKoinPalette(this.label, this.description);
  final String label;
  final String description;
}

/// Visual tokens used across OpenKoin.
class OpenKoinThemeTokens extends ThemeExtension<OpenKoinThemeTokens> {
  const OpenKoinThemeTokens({
    required this.palette,
    required this.brightness,
    required this.backgroundGradient,
    required this.heroGradient,
    required this.fabGradient,
    required this.orbPrimary,
    required this.orbSecondary,
    required this.orbTertiary,
    required this.glassSurface,
    required this.glassStrong,
    required this.glassBorder,
    required this.dockBackground,
    required this.drawerBackground,
    required this.textPrimary,
    required this.textMuted,
    required this.accent,
    required this.accentSecondary,
    required this.onFab,
    required this.onHero,
    required this.positive,
    required this.warning,
    required this.negative,
    required this.trackColor,
    required this.pastelBlue,
    required this.pastelLilac,
    required this.pastelOrange,
    required this.pastelMint,
    required this.inkStrong,
    required this.onInk,
  });

  final OpenKoinPalette palette;
  final Brightness brightness;
  final Gradient backgroundGradient;
  final Gradient heroGradient;
  final Gradient fabGradient;
  final Color orbPrimary;
  final Color orbSecondary;
  final Color orbTertiary;
  final Color glassSurface;
  final Color glassStrong;
  final Color glassBorder;
  final Color dockBackground;
  final Color drawerBackground;
  final Color textPrimary;
  final Color textMuted;
  final Color accent;
  final Color accentSecondary;
  final Color onFab;
  final Color onHero;
  final Color positive;
  final Color warning;
  final Color negative;
  final Color trackColor;
  final Color pastelBlue;
  final Color pastelLilac;
  final Color pastelOrange;
  final Color pastelMint;
  final Color inkStrong;
  final Color onInk;

  List<Color> get pastelCycle =>
      [pastelBlue, pastelLilac, pastelOrange, pastelMint];

  static OpenKoinThemeTokens fromPalette([OpenKoinPalette? _]) {
    return const OpenKoinThemeTokens(
      palette: OpenKoinPalette.light,
      brightness: Brightness.light,
      backgroundGradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFFF6F7FB), Color(0xFFFAFAFD), Color(0xFFF2F5FA)],
      ),
      heroGradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFF9EB9FF), Color(0xFF8AA8FF)],
      ),
      fabGradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFF0F172A), Color(0xFF1E293B)],
      ),
      orbPrimary: Color(0x289EB9FF),
      orbSecondary: Color(0x22E89DFF),
      orbTertiary: Color(0x22FFAD5C),
      glassSurface: Color(0xF2FFFFFF),
      glassStrong: Color(0xFFFFFFFF),
      glassBorder: Color(0x160F172A),
      dockBackground: Color(0xECFFFFFF),
      drawerBackground: Color(0xFFFAFBFD),
      textPrimary: Color(0xFF0F1115),
      textMuted: Color(0xFF5F6675),
      accent: Color(0xFF0284C7),
      accentSecondary: Color(0xFF0F1115),
      onFab: Color(0xFFFFFFFF),
      onHero: Color(0xFF0F1115),
      positive: Color(0xFF059669),
      warning: Color(0xFFD97706),
      negative: Color(0xFFE11D48),
      trackColor: Color(0x1A0F172A),
      pastelBlue: Color(0xFF9EB9FF),
      pastelLilac: Color(0xFFE9A8FF),
      pastelOrange: Color(0xFFFFA84C),
      pastelMint: Color(0xFFA2ECC8),
      inkStrong: Color(0xFF0F1115),
      onInk: Color(0xFFFFFFFF),
    );
  }

  static ThemeData buildThemeData([OpenKoinPalette? palette]) {
    final tokens = fromPalette(palette);
    final base = ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: ColorScheme.fromSeed(
        seedColor: tokens.accent,
        brightness: Brightness.light,
      ),
      scaffoldBackgroundColor: Colors.transparent,
    );

    return base.copyWith(
      textTheme: base.textTheme.apply(
        bodyColor: tokens.textPrimary,
        displayColor: tokens.textPrimary,
      ),
      iconTheme: IconThemeData(color: tokens.textPrimary),
      extensions: [tokens],
    );
  }

  @override
  OpenKoinThemeTokens copyWith({OpenKoinPalette? palette}) => fromPalette();

  @override
  OpenKoinThemeTokens lerp(
    covariant ThemeExtension<OpenKoinThemeTokens>? other,
    double t,
  ) =>
      this;
}

extension OpenKoinThemeContext on BuildContext {
  OpenKoinThemeTokens get koinTheme =>
      Theme.of(this).extension<OpenKoinThemeTokens>() ??
      OpenKoinThemeTokens.fromPalette();
}
