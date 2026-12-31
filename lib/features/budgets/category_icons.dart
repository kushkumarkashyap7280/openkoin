import 'package:flutter/material.dart';

const List<String> kCategoryColors = [
  '#0284C7',
  '#38BDF8',
  '#059669',
  '#8B5CF6',
  '#EC4899',
  '#F59E0B',
  '#EF4444',
  '#64748B',
];

Color categoryColorFromHex(String hex, Color fallback) {
  final cleaned = hex.replaceAll('#', '');
  final parsed =
      int.tryParse(cleaned.length == 6 ? 'FF$cleaned' : cleaned, radix: 16);
  return parsed != null ? Color(parsed) : fallback;
}

/// Returns a crisp 1-letter uppercase badge label for a category name.
String categoryInitial(String name, {String fallback = '•'}) {
  final trimmed = name.trim();
  if (trimmed.isEmpty) return fallback;
  return trimmed.characters.first.toUpperCase();
}

/// Simple color-circle + initial badge replacing heavy multi-icon pickers.
class CategoryBadge extends StatelessWidget {
  const CategoryBadge({
    super.key,
    required this.name,
    required this.colorHex,
    this.size = 42,
    this.fallbackColor,
    this.textColor = Colors.white,
  });

  final String name;
  final String colorHex;
  final double size;
  final Color? fallbackColor;
  final Color textColor;

  @override
  Widget build(BuildContext context) {
    final bg = categoryColorFromHex(colorHex, fallbackColor ?? const Color(0xFF0F1115));
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(shape: BoxShape.circle, color: bg),
      child: Center(
        child: Text(
          categoryInitial(name, fallback: '?'),
          style: TextStyle(
            fontSize: size * 0.42,
            fontWeight: FontWeight.w900,
            color: textColor,
          ),
        ),
      ),
    );
  }
}
