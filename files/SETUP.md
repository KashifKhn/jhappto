# jhappto — Setup & Integration Guide

## 1. Create the Flutter project

```bash
flutter create jhappto --org dev.kashifkhan --platforms android
cd jhappto
```

## 2. Drop in the source files

Copy the files from this package into your project:

```
lib/
  main.dart                        ← replace generated
  warning_screen_main.dart         ← new
  screens/
    onboarding_screen.dart
    home_screen.dart
    app_picker_screen.dart
    warning_screen.dart
    analytics_screen.dart
  services/
    permission_service.dart
    target_apps_service.dart
    warning_service.dart
    cooldown_model.dart

android/app/
  src/main/
    AndroidManifest.xml            ← replace generated
    kotlin/dev/kashifkhan/jhappto/
      MainActivity.kt              ← replace generated
      JhapptoAccessibilityService.kt
      WarningActivity.kt
      BootReceiver.kt
    res/
      xml/accessibility_service_config.xml
      values/strings.xml
      values/styles.xml
  build.gradle                     ← replace generated
  proguard-rules.pro
```

## 3. Add your media assets

Place your files at:
```
assets/
  media/
    slap_video.mp4      ← your slap video (portrait, keep under 5MB)
    reaction.gif        ← short reaction loop GIF
  audio/
    slap_sfx.mp3        ← slap sound effect
```

## 4. Update pubspec.yaml

Replace the generated pubspec.yaml with the provided one.
Then run:

```bash
flutter pub get
```

## 5. Update android/build.gradle (project level)

Make sure your kotlin_version is at least 1.7.0:

```groovy
buildscript {
    ext.kotlin_version = '1.9.0'
    ...
}
```

## 6. Run on a real Android device

```bash
flutter run --debug
```

⚠️  The AccessibilityService does NOT work on emulators reliably.
    Always test on a real device.

## 7. Grant the permission

On first launch, the onboarding flow will guide you through:
1. Opening Accessibility Settings
2. Finding "jhappto Food Guard"
3. Toggling it ON
4. Exempting from battery optimisation (Samsung/Xiaomi especially)

## 8. Test the intercept

1. Open jhappto → go to Guarded Apps → toggle Foodpanda or UberEats ON
2. Press home button
3. Open the food app
4. The slap screen should appear within ~200ms

---

## Troubleshooting

### Intercept doesn't fire
- Confirm Accessibility service is ON in Settings → Accessibility
- On Samsung: Settings → Apps → jhappto → Battery → Unrestricted
- On Xiaomi: Security app → Permissions → jhappto → Autostart ON
- Check Logcat: `adb logcat -s JhapptoWatchdog`

### Volume not spiking
- Check MODIFY_AUDIO_SETTINGS is in manifest
- Some DND/focus modes block volume changes — this is expected

### WarningActivity doesn't show
- Confirm `getDartEntrypointFunctionName()` returns `"warningMain"`
- Confirm `warningMain()` is annotated with `@pragma('vm:entry-point')`
- Check Logcat: `adb logcat -s WarningActivity`

### App picker shows no apps
- QUERY_ALL_PACKAGES permission required on Android 11+
- Some ROMs require a manual permission grant: Settings → Apps → jhappto → Permissions

---

## Key Architecture Notes

| Concern | Solution |
|---|---|
| Intercept latency | Kotlin reads SharedPreferences directly (no method channel) |
| Volume restore on crash | Saved before spike; restored in `onDestroy()` |
| Duplicate triggers | 2-second debounce per package name |
| Service killed by OS | Battery optimisation exemption + BootReceiver |
| Back button bypass | `onBackPressed()` is no-op in WarningActivity |
| Obfuscation breaking service | ProGuard `-keep` rules for all 4 classes |

---

## File the assets correctly

The `slap_video.mp4` should be:
- **Portrait orientation** (9:16 ratio ideal)
- **Under 5MB** for instant playback (no buffering)
- **Loopable** or ending on a frozen final frame

The `slap_sfx.mp3` should be:
- **Under 500KB**
- **Starts with impact** — no silent intro
- **1–3 seconds long**
