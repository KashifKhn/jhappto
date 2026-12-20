import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:jhappto/services/target_apps_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('target packages', () {
    test('round-trips through storage', () async {
      await TargetAppsService.saveTargetPackages(
          {'com.ubercab.eats', 'com.talabat'});
      expect(
        await TargetAppsService.getTargetPackages(),
        {'com.ubercab.eats', 'com.talabat'},
      );
    });

    test('is empty when unset', () async {
      expect(await TargetAppsService.getTargetPackages(), isEmpty);
    });

    test('recovers from malformed json', () async {
      SharedPreferences.setMockInitialValues({
        'flutter.jhappto_target_packages': 'not json',
      });
      expect(await TargetAppsService.getTargetPackages(), isEmpty);
    });

    test('add and remove mutate the stored set', () async {
      await TargetAppsService.addTarget('com.dd.doordash');
      await TargetAppsService.addTarget('com.glovo');
      await TargetAppsService.removeTarget('com.dd.doordash');
      expect(await TargetAppsService.getTargetPackages(), {'com.glovo'});
    });

    test('writes the json the accessibility service parses', () async {
      await TargetAppsService.saveTargetPackages({'com.talabat'});
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString('jhappto_target_packages');
      expect(jsonDecode(raw!), ['com.talabat']);
    });

    test('seeds all detected apps when unset', () async {
      await TargetAppsService.seedDefaultTargets(
          ['com.ubercab.eats', 'com.talabat']);
      expect(
        await TargetAppsService.getTargetPackages(),
        {'com.ubercab.eats', 'com.talabat'},
      );
    });

    test('does not overwrite an existing selection', () async {
      await TargetAppsService.seedDefaultTargets(['com.ubercab.eats']);
      await TargetAppsService.saveTargetPackages({});
      await TargetAppsService.seedDefaultTargets(['com.talabat']);
      expect(await TargetAppsService.getTargetPackages(), isEmpty);
    });

    test('leaves storage unset when nothing is detected', () async {
      await TargetAppsService.seedDefaultTargets([]);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.containsKey('jhappto_target_packages'), isFalse);
    });
  });

  group('cooldown', () {
    test('is null when unset', () async {
      expect(await TargetAppsService.getCooldownExpiry(), isNull);
    });

    test('is null once expired', () async {
      SharedPreferences.setMockInitialValues({
        'flutter.jhappto_cooldown_until': DateTime.now()
            .subtract(const Duration(minutes: 1))
            .millisecondsSinceEpoch,
      });
      expect(await TargetAppsService.getCooldownExpiry(), isNull);
    });

    test('returns the expiry while still active', () async {
      final until = DateTime.now().add(const Duration(minutes: 15));
      SharedPreferences.setMockInitialValues({
        'flutter.jhappto_cooldown_until': until.millisecondsSinceEpoch,
      });
      final got = await TargetAppsService.getCooldownExpiry();
      expect(got?.millisecondsSinceEpoch, until.millisecondsSinceEpoch);
    });

    test('clearCooldown removes an active cooldown', () async {
      SharedPreferences.setMockInitialValues({
        'flutter.jhappto_cooldown_until': DateTime.now()
            .add(const Duration(minutes: 15))
            .millisecondsSinceEpoch,
      });
      await TargetAppsService.clearCooldown();
      expect(await TargetAppsService.getCooldownExpiry(), isNull);
    });
  });

  group('intercept count', () {
    test('defaults to zero', () async {
      expect(await TargetAppsService.getInterceptCount(), 0);
    });

    test('reads the value written by the native service', () async {
      SharedPreferences.setMockInitialValues(
          {'flutter.jhappto_intercept_count': 7});
      expect(await TargetAppsService.getInterceptCount(), 7);
    });

    test('reset returns the count to zero', () async {
      SharedPreferences.setMockInitialValues(
          {'flutter.jhappto_intercept_count': 7});
      await TargetAppsService.resetInterceptCount();
      expect(await TargetAppsService.getInterceptCount(), 0);
    });

    test('savings scale with the count', () async {
      SharedPreferences.setMockInitialValues(
          {'flutter.jhappto_intercept_count': 3});
      expect(await TargetAppsService.estimatedSavings(), 24.0);
      expect(await TargetAppsService.estimatedSavings(avgOrder: 10), 30.0);
    });
  });

  group('custom app names', () {
    test('round-trips a display label', () async {
      await TargetAppsService.saveCustomAppName(
          'com.example.delivery', 'That burger app');

      expect(
        await TargetAppsService.getCustomAppNames(),
        {'com.example.delivery': 'That burger app'},
      );
    });

    test('an empty label removes the entry', () async {
      await TargetAppsService.saveCustomAppName(
          'com.example.delivery', 'Burger');
      await TargetAppsService.saveCustomAppName('com.example.delivery', '  ');

      expect(await TargetAppsService.getCustomAppNames(), isEmpty);
    });

    test('recovers from malformed json', () async {
      SharedPreferences.setMockInitialValues({
        'flutter.jhappto_custom_app_names': 'not json',
      });
      expect(await TargetAppsService.getCustomAppNames(), isEmpty);
    });
  });
}
