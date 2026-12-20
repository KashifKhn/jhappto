import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'currency_service.dart';
import 'prefs_keys.dart';

class TargetAppsService {
  /// The accessibility service writes to the same store from another process,
  /// so the Dart-side cache has to be refreshed before every read.
  static Future<SharedPreferences> _fresh() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.reload();
    return prefs;
  }

  static Future<Set<String>> getTargetPackages() async {
    final prefs = await _fresh();
    final raw = prefs.getString(PrefsKeys.targetPackages);
    if (raw == null) {
      return {};
    }
    try {
      return (jsonDecode(raw) as List).cast<String>().toSet();
    } catch (_) {
      return {};
    }
  }

  /// On a fresh install the guarded-app list has never been saved. Seed it
  /// with every detected food app so protection is on out of the box. Once the
  /// key exists, the user's explicit selection is never overwritten.
  static Future<void> seedDefaultTargets(
      Iterable<String> detectedPackages) async {
    final prefs = await _fresh();
    if (prefs.containsKey(PrefsKeys.targetPackages)) {
      return;
    }
    final defaults = detectedPackages.toSet();
    if (defaults.isEmpty) {
      return;
    }
    await prefs.setString(
      PrefsKeys.targetPackages,
      jsonEncode(defaults.toList()),
    );
  }

  static Future<void> saveTargetPackages(Set<String> packages) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
        PrefsKeys.targetPackages, jsonEncode(packages.toList()));
  }

  static Future<void> addTarget(String pkg) async {
    final current = await getTargetPackages();
    current.add(pkg);
    await saveTargetPackages(current);
  }

  static Future<void> removeTarget(String pkg) async {
    final current = await getTargetPackages();
    current.remove(pkg);
    await saveTargetPackages(current);
  }

  /// Display labels for packages the user added manually. Native code uses the
  /// same map so the warning screen can show a friendly name.
  static Future<Map<String, String>> getCustomAppNames() async {
    final prefs = await _fresh();
    final raw = prefs.getString(PrefsKeys.customAppNames);
    if (raw == null) {
      return {};
    }
    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      return decoded.map(
        (key, value) => MapEntry(key, value.toString()),
      );
    } catch (_) {
      return {};
    }
  }

  static Future<void> saveCustomAppName(String pkg, String name) async {
    final prefs = await SharedPreferences.getInstance();
    final current = await getCustomAppNames();
    final trimmed = name.trim();
    if (trimmed.isEmpty) {
      current.remove(pkg);
    } else {
      current[pkg] = trimmed;
    }
    await prefs.setString(PrefsKeys.customAppNames, jsonEncode(current));
  }

  static Future<DateTime?> getCooldownExpiry() async {
    final prefs = await _fresh();
    final ts = prefs.getInt(PrefsKeys.cooldownUntil) ?? 0;
    if (ts == 0) {
      return null;
    }
    final dt = DateTime.fromMillisecondsSinceEpoch(ts);
    return dt.isAfter(DateTime.now()) ? dt : null;
  }

  static Future<void> clearCooldown() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(PrefsKeys.cooldownUntil);
  }

  static Future<int> getInterceptCount() async {
    final prefs = await _fresh();
    return prefs.getInt(PrefsKeys.interceptCount) ?? 0;
  }

  static Future<void> resetInterceptCount() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(PrefsKeys.interceptCount, 0);
  }

  /// Written by the accessibility service every 30s. A stale value means the
  /// watchdog was killed by the OS or an aggressive OEM battery manager.
  static Future<DateTime?> getHeartbeat() async {
    final prefs = await _fresh();
    final ts = prefs.getInt(PrefsKeys.heartbeatMs) ?? 0;
    if (ts == 0) {
      return null;
    }
    return DateTime.fromMillisecondsSinceEpoch(ts);
  }

  /// Savings in local currency. Falls back to the resolved locale's typical
  /// order price when no explicit amount is given.
  static Future<double> estimatedSavings({double? avgOrder}) async {
    final count = await getInterceptCount();
    final price = avgOrder ?? (await CurrencyService.resolve()).avgOrder;
    return count * price;
  }
}
