import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'currency_service.dart';
import 'prefs_keys.dart';

class StatsSnapshot {
  final int count;
  final int todayCount;
  final int weekCount;
  final int streak;
  final int bestStreak;
  final int daysSinceInstall;
  final int daysSinceLast;
  final double dailyAverage;
  final DateTime? firstInstall;
  final DateTime? lastIntercept;

  const StatsSnapshot({
    required this.count,
    required this.todayCount,
    required this.weekCount,
    required this.streak,
    required this.bestStreak,
    required this.daysSinceInstall,
    required this.daysSinceLast,
    required this.dailyAverage,
    this.firstInstall,
    this.lastIntercept,
  });

  String get title {
    if (count >= 50) return 'Michelin-star willpower';
    if (count >= 25) return 'Sous chef of self-control';
    if (count >= 10) return 'Kitchen apprentice';
    if (count >= 1) return 'Line cook in training';
    return 'Fresh off the delivery app';
  }

  String get nextTitle {
    if (count >= 50) return 'Maxed out. Mom is speechless.';
    if (count >= 25) return '${50 - count} more for Michelin-star willpower';
    if (count >= 10) return '${25 - count} more for Sous chef of self-control';
    if (count >= 1) return '${10 - count} more for Kitchen apprentice';
    return 'First interception unlocks Line cook in training';
  }

  String shareText(Money money) {
    final saved = money.format(weekCount * money.avgOrder);
    return 'jhappto kept me out of a delivery app $count time${count == 1 ? '' : 's'} '
        '($weekCount this week, ~$saved saved). Current streak: $streak day'
        '${streak == 1 ? '' : 's'}. $title.';
  }
}

class StatsService {
  static DateTime _day(DateTime value) =>
      DateTime(value.year, value.month, value.day);

  static Future<List<DateTime>> getHistory() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.reload();
    final raw = prefs.getString(PrefsKeys.interceptHistory);
    if (raw == null) {
      return [];
    }
    try {
      final decoded = jsonDecode(raw) as List;
      return decoded
          .map((e) => DateTime.fromMillisecondsSinceEpoch((e as num).toInt()))
          .toList()
        ..sort();
    } catch (_) {
      return [];
    }
  }

  static Future<DateTime> ensureFirstInstall() async {
    final prefs = await SharedPreferences.getInstance();
    final existing = prefs.getInt(PrefsKeys.firstInstallMs);
    if (existing != null && existing > 0) {
      return DateTime.fromMillisecondsSinceEpoch(existing);
    }
    final now = DateTime.now();
    await prefs.setInt(PrefsKeys.firstInstallMs, now.millisecondsSinceEpoch);
    return now;
  }

  static Future<StatsSnapshot> snapshot() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.reload();

    final firstInstall = await ensureFirstInstall();
    final count = prefs.getInt(PrefsKeys.interceptCount) ?? 0;
    final history = await getHistory();
    final today = _day(DateTime.now());
    final days = history.map(_day).toSet();

    final todayCount = history.where((t) => _day(t) == today).length;
    final weekStart = today.subtract(const Duration(days: 6));
    final weekCount = history.where((t) => !_day(t).isBefore(weekStart)).length;

    var streak = 0;
    var cursor =
        days.contains(today) ? today : today.subtract(const Duration(days: 1));
    while (days.contains(cursor)) {
      streak++;
      cursor = cursor.subtract(const Duration(days: 1));
    }

    var bestStreak = 0;
    var run = 0;
    DateTime? previous;
    for (final d in days.toList()..sort()) {
      run =
          previous != null && d.difference(previous).inDays == 1 ? run + 1 : 1;
      if (run > bestStreak) {
        bestStreak = run;
      }
      previous = d;
    }

    final daysSinceInstall = today.difference(_day(firstInstall)).inDays + 1;
    final lastIntercept = history.isEmpty ? null : history.last;

    return StatsSnapshot(
      count: count,
      todayCount: todayCount,
      weekCount: weekCount,
      streak: streak,
      bestStreak: bestStreak,
      daysSinceInstall: daysSinceInstall < 1 ? 1 : daysSinceInstall,
      daysSinceLast: lastIntercept == null
          ? -1
          : today.difference(_day(lastIntercept)).inDays,
      dailyAverage: count / (daysSinceInstall < 1 ? 1 : daysSinceInstall),
      firstInstall: firstInstall,
      lastIntercept: lastIntercept,
    );
  }

  static Future<void> reset() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(PrefsKeys.interceptHistory);
    await prefs.setInt(PrefsKeys.interceptCount, 0);
    await prefs.remove(PrefsKeys.cooldownUntil);
    await prefs.setInt(
        PrefsKeys.firstInstallMs, DateTime.now().millisecondsSinceEpoch);
  }
}
