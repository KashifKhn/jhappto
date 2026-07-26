import 'package:flutter/services.dart';

class PermissionService {
  static const _ch = MethodChannel('dev.kashifkhan.jhappto/permissions');

  static Future<bool> isAccessibilityServiceEnabled() async {
    try {
      return await _ch.invokeMethod<bool>('isAccessibilityEnabled') ?? false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  static Future<void> openAccessibilitySettings() async {
    await _ch.invokeMethod('openAccessibilitySettings');
  }

  static Future<bool> canDrawOverlays() async {
    try {
      return await _ch.invokeMethod<bool>('canDrawOverlays') ?? false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  static Future<void> openOverlaySettings() async {
    await _ch.invokeMethod('openOverlaySettings');
  }

  static Future<List<FoodApp>> getKnownFoodApps() async {
    try {
      final raw = await _ch.invokeListMethod<Map<Object?, Object?>>('getKnownFoodApps');
      if (raw == null) {
        return [];
      }
      return raw
          .map(
            (e) => FoodApp(
              packageName: e['packageName']! as String,
              appName: e['appName']! as String,
            ),
          )
          .toList();
    } on PlatformException {
      return [];
    } on MissingPluginException {
      return [];
    }
  }
}

class FoodApp {
  final String packageName;
  final String appName;

  const FoodApp({required this.packageName, required this.appName});
}
