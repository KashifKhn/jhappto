import 'package:flutter/services.dart';

class WarningService {
  static const _ch = MethodChannel('dev.kashifkhan.jhappto/warning');

  static const _fallback = <String, String>{
    'packageName': '',
    'appName': 'that food app',
    'isTest': 'false',
  };

  static Future<Map<String, String>> getInterceptedApp() async {
    try {
      final result =
          await _ch.invokeMapMethod<String, String>('getInterceptedApp');
      return result ?? _fallback;
    } catch (_) {
      // Missing plugin in tests, or a malformed payload from an OEM build.
      return _fallback;
    }
  }

  static Future<void> dismiss() async {
    await _invoke('dismissWarning');
  }

  static Future<void> startCooldown({required int minutes}) async {
    await _invoke('startCooldown', {'minutes': minutes});
  }

  static Future<void> notifySfxComplete() async {
    await _invoke('sfxComplete');
  }

  static Future<void> _invoke(String method,
      [Map<String, Object?>? args]) async {
    try {
      await _ch.invokeMethod<void>(method, args);
    } catch (_) {
      // The activity is finishing, or this is a non-Android target.
    }
  }
}
