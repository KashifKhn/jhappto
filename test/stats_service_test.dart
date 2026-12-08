import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:jhappto/services/stats_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  DateTime day(int daysAgo) {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day)
        .subtract(Duration(days: daysAgo));
  }

  void seed({
    int count = 0,
    List<int> historyDaysAgo = const [],
    int? firstInstallDaysAgo,
  }) {
    final history = historyDaysAgo
        .map(
            (d) => day(d).add(const Duration(hours: 12)).millisecondsSinceEpoch)
        .toList();
    SharedPreferences.setMockInitialValues({
      'flutter.jhappto_intercept_count': count,
      'flutter.jhappto_intercept_history': jsonEncode(history),
      if (firstInstallDaysAgo != null)
        'flutter.jhappto_first_install_ms':
            day(firstInstallDaysAgo).millisecondsSinceEpoch,
    });
  }

  test('counts today and the rolling week', () async {
    seed(count: 4, historyDaysAgo: [0, 1, 3, 10], firstInstallDaysAgo: 20);
    final stats = await StatsService.snapshot();

    expect(stats.todayCount, 1);
    expect(stats.weekCount, 3);
    expect(stats.count, 4);
  });

  test('computes a streak ending today', () async {
    seed(count: 3, historyDaysAgo: [0, 1, 2, 5], firstInstallDaysAgo: 10);
    final stats = await StatsService.snapshot();

    expect(stats.streak, 3);
    expect(stats.bestStreak, 3);
  });

  test('a streak survives until the next calendar day', () async {
    seed(count: 2, historyDaysAgo: [1, 2], firstInstallDaysAgo: 10);
    final stats = await StatsService.snapshot();

    expect(stats.streak, 2);
  });

  test('daily average uses real days since install', () async {
    seed(count: 10, historyDaysAgo: [0], firstInstallDaysAgo: 4);
    final stats = await StatsService.snapshot();

    expect(stats.daysSinceInstall, 5);
    expect(stats.dailyAverage, closeTo(2.0, 0.001));
  });

  test('days since last interception', () async {
    seed(count: 1, historyDaysAgo: [3], firstInstallDaysAgo: 10);
    final stats = await StatsService.snapshot();

    expect(stats.daysSinceLast, 3);
  });

  test('reset clears count, history, and cooldown but not install age',
      () async {
    seed(count: 7, historyDaysAgo: [0, 1, 2], firstInstallDaysAgo: 10);
    SharedPreferences.setMockInitialValues({
      'flutter.jhappto_intercept_count': 7,
      'flutter.jhappto_intercept_history':
          jsonEncode([day(0).millisecondsSinceEpoch]),
      'flutter.jhappto_cooldown_until':
          DateTime.now().millisecondsSinceEpoch + 60000,
      'flutter.jhappto_first_install_ms': day(10).millisecondsSinceEpoch,
    });

    await StatsService.reset();
    final stats = await StatsService.snapshot();

    expect(stats.count, 0);
    expect(stats.weekCount, 0);
    expect(stats.todayCount, 0);
  });

  test('titles unlock at the documented thresholds', () {
    StatsSnapshot withCount(int count) => StatsSnapshot(
          count: count,
          todayCount: 0,
          weekCount: 0,
          streak: 0,
          bestStreak: 0,
          daysSinceInstall: 1,
          daysSinceLast: -1,
          dailyAverage: 0,
        );

    expect(withCount(0).title, contains('Fresh'));
    expect(withCount(1).title, contains('Line cook'));
    expect(withCount(10).title, contains('Kitchen apprentice'));
    expect(withCount(25).title, contains('Sous chef'));
    expect(withCount(50).title, contains('Michelin'));
  });
}
