import 'package:flutter/services.dart';

class PermissionService {
  static const _ch = MethodChannel('dev.kashifkhan.jhappto/permissions');

  static Future<T?> _invoke<T>(String method,
      [Map<String, Object?>? args]) async {
    try {
      return await _ch.invokeMethod<T>(method, args);
    } on PlatformException {
      return null;
    } on MissingPluginException {
      return null;
    }
  }

  static Future<bool> isAccessibilityServiceEnabled() async {
    return await _invoke<bool>('isAccessibilityEnabled') ?? false;
  }

  static Future<void> openAccessibilitySettings() async {
    await _invoke<void>('openAccessibilitySettings');
  }

  static Future<bool> canDrawOverlays() async {
    return await _invoke<bool>('canDrawOverlays') ?? false;
  }

  static Future<void> openOverlaySettings() async {
    await _invoke<void>('openOverlaySettings');
  }

  static Future<List<FoodApp>> getKnownFoodApps() async {
    final raw = await _invoke<List<Object?>>('getKnownFoodApps');
    if (raw == null) {
      return [];
    }
    return raw
        .cast<Map<Object?, Object?>>()
        .map(
          (e) => FoodApp(
            packageName: e['packageName']! as String,
            appName: e['appName']! as String,
          ),
        )
        .toList();
  }

  static Future<String?> getAppVersion() async {
    final version = await _invoke<String>('getAppVersion');
    return (version == null || version.isEmpty) ? null : version;
  }

  static Future<void> triggerTestWarning() async {
    await _invoke<void>('triggerTestWarning');
  }

  static Future<bool> isIgnoringBatteryOptimizations() async {
    return await _invoke<bool>('isIgnoringBatteryOptimizations') ?? true;
  }

  static Future<void> openBatteryOptimizationSettings() async {
    await _invoke<void>('openBatteryOptimizationSettings');
  }

  static Future<void> requestIgnoreBatteryOptimizations() async {
    await _invoke<void>('requestIgnoreBatteryOptimizations');
  }

  static Future<bool> canPostNotifications() async {
    return await _invoke<bool>('canPostNotifications') ?? false;
  }

  static Future<bool> requestPostNotifications() async {
    return await _invoke<bool>('requestPostNotifications') ?? false;
  }

  static Future<void> openNotificationSettings() async {
    await _invoke<void>('openNotificationSettings');
  }

  static Future<bool> setDailyNudge({
    required bool enabled,
    required int hour,
    required int minute,
  }) async {
    return await _invoke<bool>('setDailyNudge', {
          'enabled': enabled,
          'hour': hour,
          'minute': minute,
        }) ??
        false;
  }

  static Future<void> shareText(String text) async {
    await _invoke<void>('shareText', {'text': text});
  }

  static Future<bool> shareFile(String path) async {
    return await _invoke<bool>('shareFile', {'path': path}) ?? false;
  }

  static Future<void> openUrl(String url) async {
    await _invoke<void>('openUrl', {'url': url});
  }
}

class FoodApp {
  final String packageName;
  final String appName;
  final bool isManual;

  const FoodApp({
    required this.packageName,
    required this.appName,
    this.isManual = false,
  });
}
