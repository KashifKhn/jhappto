import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

class TargetAppsService {
  static const _keyPackages   = 'jhappto_target_packages';
  static const _keyCooldown   = 'jhappto_cooldown_until';
  static const _keyIntercepts = 'jhappto_intercept_count';

  // ── Target packages ────────────────────────────────────────────

  static Future<Set<String>> getTargetPackages() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_keyPackages);
    if (raw == null) return {};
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

  // ── Cooldown ────────────────────────────────────────────────────

  static Future<void> startCooldown() async {
    final prefs = await SharedPreferences.getInstance();
    final until = DateTime.now().millisecondsSinceEpoch + (15 * 60 * 1000);
    await prefs.setInt(_keyCooldown, until);
  }

  static Future<DateTime?> getCooldownExpiry() async {
    final prefs = await SharedPreferences.getInstance();
    final ts = prefs.getInt(_keyCooldown) ?? 0;
    if (ts == 0) return null;
    final dt = DateTime.fromMillisecondsSinceEpoch(ts);
    return dt.isAfter(DateTime.now()) ? dt : null;
  }

  static Future<void> clearCooldown() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_keyCooldown);
  }

  // ── Analytics ───────────────────────────────────────────────────

  static Future<int> getInterceptCount() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_keyIntercepts) ?? 0;
  }

  /// Estimated money saved — assumes $8 average order value
  static Future<double> estimatedSavings({double avgOrder = 8.0}) async {
    final count = await getInterceptCount();
    return count * avgOrder;
  }
}
