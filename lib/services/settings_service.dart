import 'package:shared_preferences/shared_preferences.dart';

import 'prefs_keys.dart';

enum RoastPack {
  classic,
  spicy;

  static RoastPack fromStorage(String? value) {
    return value == 'spicy' ? RoastPack.spicy : RoastPack.classic;
  }

  String get storage => this == RoastPack.spicy ? 'spicy' : 'classic';
}

enum DeterrentIntensity {
  fullScreen,
  gentle;

  static DeterrentIntensity fromStorage(String? value) {
    return value == 'gentle'
        ? DeterrentIntensity.gentle
        : DeterrentIntensity.fullScreen;
  }

  String get storage => this == DeterrentIntensity.gentle ? 'gentle' : 'full';
}

class AppSettings {
  final bool soundEnabled;
  final bool videoEnabled;
  final DeterrentIntensity intensity;
  final int cooldownMinutes;
  final bool nudgeEnabled;
  final int nudgeHour;
  final int nudgeMinute;
  final RoastPack roastPack;

  const AppSettings({
    this.soundEnabled = true,
    this.videoEnabled = true,
    this.intensity = DeterrentIntensity.fullScreen,
    this.cooldownMinutes = 15,
    this.nudgeEnabled = false,
    this.nudgeHour = 20,
    this.nudgeMinute = 0,
    this.roastPack = RoastPack.classic,
  });

  AppSettings copyWith({
    bool? soundEnabled,
    bool? videoEnabled,
    DeterrentIntensity? intensity,
    int? cooldownMinutes,
    bool? nudgeEnabled,
    int? nudgeHour,
    int? nudgeMinute,
    RoastPack? roastPack,
  }) {
    return AppSettings(
      soundEnabled: soundEnabled ?? this.soundEnabled,
      videoEnabled: videoEnabled ?? this.videoEnabled,
      intensity: intensity ?? this.intensity,
      cooldownMinutes: cooldownMinutes ?? this.cooldownMinutes,
      nudgeEnabled: nudgeEnabled ?? this.nudgeEnabled,
      nudgeHour: nudgeHour ?? this.nudgeHour,
      nudgeMinute: nudgeMinute ?? this.nudgeMinute,
      roastPack: roastPack ?? this.roastPack,
    );
  }
}

class SettingsService {
  static const defaultCooldownMinutes = 15;

  static Future<AppSettings> load() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.reload();
    return AppSettings(
      soundEnabled: prefs.getBool(PrefsKeys.soundEnabled) ?? true,
      videoEnabled: prefs.getBool(PrefsKeys.videoEnabled) ?? true,
      intensity:
          DeterrentIntensity.fromStorage(prefs.getString(PrefsKeys.intensity)),
      cooldownMinutes:
          _sanitizeCooldown(prefs.getInt(PrefsKeys.cooldownMinutes)),
      nudgeEnabled: prefs.getBool(PrefsKeys.nudgeEnabled) ?? false,
      nudgeHour: (prefs.getInt(PrefsKeys.nudgeHour) ?? 20).clamp(0, 23),
      nudgeMinute: (prefs.getInt(PrefsKeys.nudgeMinute) ?? 0).clamp(0, 59),
      roastPack: RoastPack.fromStorage(prefs.getString(PrefsKeys.roastPack)),
    );
  }

  static Future<void> save(AppSettings settings) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(PrefsKeys.soundEnabled, settings.soundEnabled);
    await prefs.setBool(PrefsKeys.videoEnabled, settings.videoEnabled);
    await prefs.setString(PrefsKeys.intensity, settings.intensity.storage);
    await prefs.setInt(
        PrefsKeys.cooldownMinutes, _sanitizeCooldown(settings.cooldownMinutes));
    await prefs.setBool(PrefsKeys.nudgeEnabled, settings.nudgeEnabled);
    await prefs.setInt(PrefsKeys.nudgeHour, settings.nudgeHour);
    await prefs.setInt(PrefsKeys.nudgeMinute, settings.nudgeMinute);
    await prefs.setString(PrefsKeys.roastPack, settings.roastPack.storage);
  }

  static int _sanitizeCooldown(int? value) {
    final minutes = value ?? defaultCooldownMinutes;
    return minutes.clamp(1, 120);
  }
}
