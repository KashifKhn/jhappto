/// Storage keys shared by Dart and Kotlin.
///
/// Android's shared_preferences plugin prefixes every key with `flutter.` on
/// disk, so the native side uses `"flutter.$key"` while Dart uses the bare key.
/// Keep this list in sync with `android/.../Prefs.kt`; `prefs_contract_test`
/// enforces that.
class PrefsKeys {
  static const targetPackages = 'jhappto_target_packages';
  static const cooldownUntil = 'jhappto_cooldown_until';
  static const interceptCount = 'jhappto_intercept_count';
  static const firstInstallMs = 'jhappto_first_install_ms';
  static const interceptHistory = 'jhappto_intercept_history';
  static const heartbeatMs = 'jhappto_heartbeat_ms';

  static const disclosureAccepted = 'jhappto_disclosure_accepted';
  static const soundEnabled = 'jhappto_sound_enabled';
  static const videoEnabled = 'jhappto_video_enabled';
  static const intensity = 'jhappto_intensity';
  static const cooldownMinutes = 'jhappto_cooldown_minutes';
  static const nudgeEnabled = 'jhappto_nudge_enabled';
  static const nudgeHour = 'jhappto_nudge_hour';
  static const nudgeMinute = 'jhappto_nudge_minute';
  static const roastPack = 'jhappto_roast_pack';
  static const customAppNames = 'jhappto_custom_app_names';

  static const all = <String>{
    targetPackages,
    cooldownUntil,
    interceptCount,
    firstInstallMs,
    interceptHistory,
    heartbeatMs,
    disclosureAccepted,
    soundEnabled,
    videoEnabled,
    intensity,
    cooldownMinutes,
    nudgeEnabled,
    nudgeHour,
    nudgeMinute,
    roastPack,
    customAppNames,
  };
}
