import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/providers/database_providers.dart';
import 'openkoin_theme.dart';

/// Persisted appearance controller (`light`, `dark`, or `system`).
class ThemePaletteNotifier extends Notifier<OpenKoinPalette> {
  bool _hydrated = false;

  @override
  OpenKoinPalette build() {
    final raw = ref.watch(settingsStreamProvider).valueOrNull?.themePalette;
    if (raw != null) {
      _hydrated = true;
      return OpenKoinPalette.fromName(raw);
    }
    return _hydrated ? state : OpenKoinPalette.light;
  }

  Future<void> setPalette(OpenKoinPalette palette) async {
    state = palette;
    try {
      await ref.read(appDatabaseProvider).updateThemePalette(palette.name);
    } catch (_) {
      // Allow in-memory switching even when DB isn't mounted in unit tests.
    }
  }
}

final themePaletteProvider =
    NotifierProvider<ThemePaletteNotifier, OpenKoinPalette>(
  ThemePaletteNotifier.new,
);
