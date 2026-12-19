import 'package:flutter/services.dart';

class SensoryService {
  static Future<void> tap({required bool hapticsEnabled, required bool soundEnabled}) async {
    if (hapticsEnabled) {
      await HapticFeedback.lightImpact();
    }
    if (soundEnabled) {
      await SystemSound.play(SystemSoundType.click);
    }
  }

  static Future<void> success({required bool hapticsEnabled, required bool soundEnabled}) async {
    if (hapticsEnabled) {
      await HapticFeedback.mediumImpact();
    }
    if (soundEnabled) {
      await SystemSound.play(SystemSoundType.click);
    }
  }
}
