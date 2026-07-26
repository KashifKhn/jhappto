import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'currency_service.dart';

class TargetAppsService {
  static const _keyPackages = 'jhappto_target_packages';
  static const _keyCooldown = 'jhappto_cooldown_until';
  static const _keyIntercepts = 'jhappto_intercept_count';

  /// The accessibility service writes to the same store from another process,
  /// so the Dart-side cache has to be refreshed before every read.
  static Future<SharedPreferences> _fresh() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.reload();
    return prefs;
  }

  static Future<Set<String>> getTargetPackages() async {
    final prefs = await _fresh();
    final raw = prefs.getString(_keyPackages);
    if (raw == null) {
      return {};
    }
    try {
      return (jsonDecode(raw) as List).cast<String>().toSet();
    } catch (_) {
      return {};
    }
  }

  static Future<void> saveTargetPackages(Set<String> packages) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyPackages, jsonEncode(packages.toList()));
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

  static Future<DateTime?> getCooldownExpiry() async {
    final prefs = await _fresh();
    final ts = prefs.getInt(_keyCooldown) ?? 0;
    if (ts == 0) {
      return null;
    }
    final dt = DateTime.fromMillisecondsSinceEpoch(ts);
    return dt.isAfter(DateTime.now()) ? dt : null;
  }

  static Future<void> clearCooldown() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_keyCooldown);
  }

  static Future<int> getInterceptCount() async {
    final prefs = await _fresh();
    return prefs.getInt(_keyIntercepts) ?? 0;
  }

  static Future<void> resetInterceptCount() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_keyIntercepts, 0);
  }

  /// Savings in local currency. Falls back to the resolved locale's typical
  /// order price when no explicit amount is given.
  static Future<double> estimatedSavings({double? avgOrder}) async {
    final count = await getInterceptCount();
    final price = avgOrder ?? (await CurrencyService.resolve()).avgOrder;
    return count * price;
  }
}
