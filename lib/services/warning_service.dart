import 'package:flutter/services.dart';

class WarningService {
  static const _ch = MethodChannel('dev.kashifkhan.jhappto/warning');

  static Future<Map<String, String>> getInterceptedApp() async {
    final result = await _ch.invokeMapMethod<String, String>('getInterceptedApp');
    return result ?? {'packageName': '', 'appName': 'that food app'};
  }

  static Future<void> dismiss() async {
    await _ch.invokeMethod('dismissWarning');
  }

  static Future<void> startCooldown() async {
    await _ch.invokeMethod('startCooldown');
  }

  static Future<void> notifySfxComplete() async {
    await _ch.invokeMethod('sfxComplete');
  }
}
