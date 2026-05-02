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

  static Future<bool> isBatteryOptimizationIgnored() async {
    try {
      return await _ch.invokeMethod<bool>('isBatteryOptimizationIgnored') ?? false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  static Future<void> requestIgnoreBatteryOptimization() async {
    await _ch.invokeMethod('requestIgnoreBatteryOptimization');
  }
}
