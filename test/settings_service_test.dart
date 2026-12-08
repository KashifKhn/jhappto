import 'package:flutter_test/flutter_test.dart';
import 'package:jhappto/services/settings_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('defaults are sensible', () async {
    final settings = await SettingsService.load();
    expect(settings.soundEnabled, isTrue);
    expect(settings.videoEnabled, isTrue);
    expect(settings.intensity, DeterrentIntensity.fullScreen);
    expect(settings.cooldownMinutes, 15);
    expect(settings.nudgeEnabled, isFalse);
    expect(settings.roastPack, RoastPack.classic);
  });

  test('round-trips every setting', () async {
    await SettingsService.save(
      const AppSettings(
        soundEnabled: false,
        videoEnabled: false,
        intensity: DeterrentIntensity.gentle,
        cooldownMinutes: 30,
        nudgeEnabled: true,
        nudgeHour: 21,
        nudgeMinute: 45,
        roastPack: RoastPack.spicy,
      ),
    );
    final loaded = await SettingsService.load();

    expect(loaded.soundEnabled, isFalse);
    expect(loaded.videoEnabled, isFalse);
    expect(loaded.intensity, DeterrentIntensity.gentle);
    expect(loaded.cooldownMinutes, 30);
    expect(loaded.nudgeEnabled, isTrue);
    expect(loaded.nudgeHour, 21);
    expect(loaded.nudgeMinute, 45);
    expect(loaded.roastPack, RoastPack.spicy);
  });

  test('clamps an invalid cooldown', () async {
    await SettingsService.save(const AppSettings(cooldownMinutes: 999));
    expect((await SettingsService.load()).cooldownMinutes, 120);
  });
}
