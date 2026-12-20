import 'package:flutter/services.dart';

/// Thin platform-channel bridge for Android FLAG_SECURE (hide in recent apps)
/// and the discreet Android Home-Screen Widget.
/// Fails silently on desktop/test environments where Android channels are absent.
class PrivacyWidgetService {
  PrivacyWidgetService._();

  static const MethodChannel _privacyChannel = MethodChannel('com.endriam.app/privacy');
  static const MethodChannel _widgetChannel = MethodChannel('com.endriam.app/widget');

  static Future<void> setSecureScreen(bool enabled) async {
    try {
      await _privacyChannel.invokeMethod<bool>('setSecureScreen', {'enabled': enabled});
    } catch (_) {
      // Safe no-op on non-Android or unit tests.
    }
  }

  /// Updates the discreet home-screen widget with generic counts only
  /// (never reveals any habit or recovery names).
  static Future<void> updateDiscreetWidget({
    required int completedToday,
    required int dueToday,
    required int cleanStreakDays,
  }) async {
    final summary = dueToday > 0 ? 'Today: $completedToday/$dueToday done' : 'Today: Ready';
    final streak = 'Streak: ${cleanStreakDays}d';
    try {
      await _widgetChannel.invokeMethod<bool>('updateWidget', {
        'summary': summary,
        'streak': streak,
      });
    } catch (_) {
      // Safe no-op on non-Android or unit tests.
    }
  }
}
