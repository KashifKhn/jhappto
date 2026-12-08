import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jhappto/services/currency_service.dart';
import 'package:jhappto/services/target_apps_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const channel = MethodChannel('dev.kashifkhan.jhappto/permissions');

  void mockCountry(String? code) {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'getCountryCode') {
        return code;
      }
      return null;
    });
  }

  setUp(() {
    CurrencyService.resetForTest();
    SharedPreferences.setMockInitialValues({});
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
  });

  group('country resolution', () {
    test('maps the device country to its local currency', () async {
      mockCountry('PK');
      final money = await CurrencyService.resolve();
      expect(money.code, 'PKR');
      expect(money.symbol, 'Rs ');
    });

    test('is case insensitive', () {
      expect(CurrencyService.forCountry('in').code, 'INR');
      expect(CurrencyService.forCountry('IN').code, 'INR');
    });

    test('falls back to USD for an unmapped country', () async {
      mockCountry('ZZ');
      expect((await CurrencyService.resolve()).code, 'USD');
    });

    test('falls back to USD when the platform returns nothing', () async {
      mockCountry(null);
      expect((await CurrencyService.resolve()).code, 'USD');
    });

    test('persists the country so a later cold start works offline', () async {
      mockCountry('JP');
      await CurrencyService.resolve();

      // Platform now yields nothing (e.g. no SIM); the stored value should win.
      CurrencyService.resetForTest();
      mockCountry(null);
      expect((await CurrencyService.resolve()).code, 'JPY');
    });

    test('caches after the first resolve', () async {
      mockCountry('GB');
      expect((await CurrencyService.resolve()).code, 'GBP');
      mockCountry('DE');
      expect((await CurrencyService.resolve()).code, 'GBP');
    });
  });

  group('formatting', () {
    test('puts the symbol on the correct side', () {
      expect(CurrencyService.forCountry('US').format(48), '\$48');
      expect(CurrencyService.forCountry('PL').format(300), '300 zł');
    });

    test('groups thousands', () {
      expect(CurrencyService.forCountry('ID').format(500000), 'Rp500,000');
      expect(CurrencyService.forCountry('PK').format(1200), 'Rs 1,200');
    });

    test('rounds to whole units for running totals', () {
      expect(CurrencyService.forCountry('GB').format(12.4), '£12');
    });

    test('formatPrecise keeps decimals only for low-denomination currencies',
        () {
      expect(CurrencyService.forCountry('US').formatPrecise(8), '\$8.00');
      expect(CurrencyService.forCountry('KR').formatPrecise(18000), '₩18,000');
    });
  });

  group('savings', () {
    test('scale with the local order price', () async {
      mockCountry('PK');
      SharedPreferences.setMockInitialValues(
          {'flutter.jhappto_intercept_count': 6});
      expect(await TargetAppsService.estimatedSavings(), 6 * 1200);
    });

    test('honour an explicit override', () async {
      mockCountry('PK');
      SharedPreferences.setMockInitialValues(
          {'flutter.jhappto_intercept_count': 3});
      expect(await TargetAppsService.estimatedSavings(avgOrder: 10), 30);
    });
  });

  test('every entry is self-consistent', () {
    for (final code in ['PK', 'IN', 'US', 'GB', 'JP', 'ID', 'PL', 'BR']) {
      final m = CurrencyService.forCountry(code);
      expect(m.avgOrder, greaterThan(0), reason: '$code has no price');
      expect(m.symbol, isNotEmpty, reason: '$code has no symbol');
      expect(m.code.length, 3, reason: '$code has a malformed ISO code');
    }
  });
}
