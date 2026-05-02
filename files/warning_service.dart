import 'package:flutter/services.dart';

/// Talks to WarningActivity.kt over the "warning" MethodChannel.
/// Used exclusively from warning_screen.dart.
class WarningService {
  static const _ch = MethodChannel('dev.kashifkhan.jhappto/warning');

  /// Returns the package name and app name of the intercepted app.
  static Future<Map<String, String>> getInterceptedApp() async {
    final result = await _ch.invokeMapMethod<String, String>('getInterceptedApp');
    return result ?? {'packageName': '', 'appName': 'that food app'};
  }

  /// User chose "Okay, I'll cook" — close the warning.
  static Future<void> dismiss() async {
    await _ch.invokeMethod('dismissWarning');
  }

  /// User chose "I'm desperate" — grant 15-min bypass and close.
  static Future<void> startCooldown() async {
    await _ch.invokeMethod('startCooldown');
  }

  /// Call after the SFX clip finishes so Kotlin can restore volume.
  static Future<void> notifySfxComplete() async {
    await _ch.invokeMethod('sfxComplete');
  }
}
