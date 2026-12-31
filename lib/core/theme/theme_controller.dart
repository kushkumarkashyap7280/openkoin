import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'openkoin_theme.dart';

/// Focused Light Mode theme controller.
class ThemePaletteNotifier extends Notifier<OpenKoinPalette> {
  @override
  OpenKoinPalette build() => OpenKoinPalette.light;

  void setPalette(OpenKoinPalette palette) => state = OpenKoinPalette.light;
}

final themePaletteProvider =
    NotifierProvider<ThemePaletteNotifier, OpenKoinPalette>(
  ThemePaletteNotifier.new,
);
