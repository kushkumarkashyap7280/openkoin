import 'package:flutter/material.dart';

/// OpenKoin theme mode matched to the Pastel Pocket Card brand:
/// - [light]: Crisp white canvas with bold pastel cards & ink-black pills
/// - [dark]: Deep obsidian canvas with tuned pastel cards & warm-white pills
/// - [system]: Follows the device's system light/dark appearance
enum OpenKoinPalette {
  light('Light', 'Bright & clean'),
  dark('Dark', 'Easy on eyes'),
  system('System', 'Match phone');

  const OpenKoinPalette(this.label, this.description);
  final String label;
  final String description;

  static OpenKoinPalette fromName(String? raw) {
    switch (raw) {
      case 'dark':
        return OpenKoinPalette.dark;
      case 'system':
        return OpenKoinPalette.system;
      case 'light':
      default:
        return OpenKoinPalette.light;
    }
  }

  ThemeMode get themeMode {
    switch (this) {
      case OpenKoinPalette.light:
        return ThemeMode.light;
      case OpenKoinPalette.dark:
        return ThemeMode.dark;
      case OpenKoinPalette.system:
        return ThemeMode.system;
    }
  }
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

  bool get isDark => brightness == Brightness.dark;

  List<Color> get pastelCycle =>
      [pastelBlue, pastelLilac, pastelOrange, pastelMint];

  /// Subtle neutral surface for inputs, pills, and secondary containers.
  Color get surfaceSubtle =>
      isDark ? const Color(0xFF1E2635) : const Color(0xFFF1F3F8);

  /// Clean elevated background for modal sheets and full-screen overlays.
  Color get sheetBackground =>
      isDark ? const Color(0xFF121722) : const Color(0xFFFAFBFD);

  /// Crisp light-mode tokens (Concept 4 Pastel Pocket Card).
  static const OpenKoinThemeTokens lightTokens = OpenKoinThemeTokens(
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

  /// Obsidian Pastel dark-mode tokens — refined dark sibling of Light Mode.
  static const OpenKoinThemeTokens darkTokens = OpenKoinThemeTokens(
    palette: OpenKoinPalette.dark,
    brightness: Brightness.dark,
    backgroundGradient: LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [Color(0xFF0A0D13), Color(0xFF0F141D), Color(0xFF0B0F17)],
    ),
    heroGradient: LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [Color(0xFF8BA8F8), Color(0xFF7B9AF2)],
    ),
    fabGradient: LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [Color(0xFFF4F6FA), Color(0xFFE5EAF2)],
    ),
    orbPrimary: Color(0x1F8BA8F8),
    orbSecondary: Color(0x18D49AF0),
    orbTertiary: Color(0x18F5A456),
    glassSurface: Color(0xE8161C27),
    glassStrong: Color(0xFF1A2230),
    glassBorder: Color(0x1CFFFFFF),
    dockBackground: Color(0xEC131924),
    drawerBackground: Color(0xFF111620),
    textPrimary: Color(0xFFF4F6FA),
    textMuted: Color(0xFF98A2B3),
    accent: Color(0xFF38BDF8),
    accentSecondary: Color(0xFFF4F6FA),
    onFab: Color(0xFF0B0E14),
    onHero: Color(0xFF0B0E14),
    positive: Color(0xFF34D399),
    warning: Color(0xFFFBBF24),
    negative: Color(0xFFFB7185),
    trackColor: Color(0x24FFFFFF),
    pastelBlue: Color(0xFF8BA8F8),
    pastelLilac: Color(0xFFD49AF0),
    pastelOrange: Color(0xFFF5A456),
    pastelMint: Color(0xFF87DDB5),
    inkStrong: Color(0xFFF4F6FA),
    onInk: Color(0xFF0B0E14),
  );

  static OpenKoinThemeTokens fromPalette([OpenKoinPalette? palette]) {
    if (palette == OpenKoinPalette.dark) return darkTokens;
    return lightTokens;
  }

  static ThemeData buildThemeData([OpenKoinPalette? palette]) {
    final isDark = palette == OpenKoinPalette.dark;
    final tokens = isDark ? darkTokens : lightTokens;
    final scheme = ColorScheme.fromSeed(
      seedColor: tokens.accent,
      brightness: tokens.brightness,
      surface: tokens.glassStrong,
    ).copyWith(
      onSurface: tokens.textPrimary,
      onSurfaceVariant: tokens.textMuted,
      primary: tokens.inkStrong,
      onPrimary: tokens.onInk,
      error: tokens.negative,
    );

    final base = ThemeData(
      useMaterial3: true,
      brightness: tokens.brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: Colors.transparent,
      canvasColor: tokens.sheetBackground,
      cardColor: tokens.glassStrong,
      dividerColor: tokens.glassBorder,
    );

    return base.copyWith(
      textTheme: base.textTheme.apply(
        bodyColor: tokens.textPrimary,
        displayColor: tokens.textPrimary,
      ),
      iconTheme: IconThemeData(color: tokens.textPrimary),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: tokens.sheetBackground,
        modalBackgroundColor: tokens.sheetBackground,
        dragHandleColor: tokens.textMuted.withValues(alpha: 0.45),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: tokens.sheetBackground,
        titleTextStyle: TextStyle(
          color: tokens.textPrimary,
          fontSize: 18,
          fontWeight: FontWeight.w800,
        ),
        contentTextStyle: TextStyle(
          color: tokens.textMuted,
          fontSize: 14,
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: isDark ? const Color(0xFF1F2735) : const Color(0xFF131720),
        contentTextStyle: const TextStyle(
          color: Color(0xFFF4F6FA),
          fontSize: 13.5,
          fontWeight: FontWeight.w600,
        ),
        actionTextColor: tokens.pastelMint,
        behavior: SnackBarBehavior.floating,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(999),
          side: BorderSide(
            color: isDark
                ? Colors.white.withValues(alpha: 0.14)
                : Colors.black.withValues(alpha: 0.08),
          ),
        ),
      ),
      extensions: [tokens],
    );
  }

  @override
  OpenKoinThemeTokens copyWith({OpenKoinPalette? palette}) =>
      fromPalette(palette ?? this.palette);

  @override
  OpenKoinThemeTokens lerp(
    covariant ThemeExtension<OpenKoinThemeTokens>? other,
    double t,
  ) {
    if (other is! OpenKoinThemeTokens) return this;
    return t < 0.5 ? this : other;
  }
}

extension OpenKoinThemeContext on BuildContext {
  OpenKoinThemeTokens get koinTheme =>
      Theme.of(this).extension<OpenKoinThemeTokens>() ??
      OpenKoinThemeTokens.lightTokens;
}
