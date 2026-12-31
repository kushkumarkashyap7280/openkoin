import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:home_widget/home_widget.dart';
import '../../domain/home_widget_data.dart';

/// Persists percentage-only OpenKoin summaries to Android SharedPreferences
/// and triggers both home-screen widgets to redraw.
class HomeWidgetSync {
  HomeWidgetSync._();

  static const String dailyWidgetAndroidName = 'DailyLimitWidgetProvider';
  static const String monthlyWidgetAndroidName = 'MonthlyCalendarWidgetProvider';

  static String? _lastSignature;

  static Future<void> sync(HomeWidgetPayload payload) async {
    if (kIsWeb || !Platform.isAndroid) return;

    final data = payload.toSharedPrefsMap();
    final signature = data.values.join('|');
    if (signature == _lastSignature) return;
    _lastSignature = signature;

    try {
      for (final entry in data.entries) {
        await HomeWidget.saveWidgetData(entry.key, entry.value);
      }
      await HomeWidget.updateWidget(androidName: dailyWidgetAndroidName);
      await HomeWidget.updateWidget(androidName: monthlyWidgetAndroidName);
    } on MissingPluginException {
      // Safe no-op in tests or environments without the Android plugin.
    } catch (_) {
      // Never block app UI if launcher widget refresh fails.
    }
  }
}
