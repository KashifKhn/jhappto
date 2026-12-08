# Play Store release checklist

## Signing

- A development upload keystore was generated at `android/upload-keystore.jks`
  with credentials in `android/key.properties` (both git-ignored).
- `android/key.properties.example` documents the expected fields.
- **Back up that keystore and password now.** Losing it means you cannot update
  the app under the same listing. For a real release, regenerate your own
  keystore and replace the values.
- CI reads these repository secrets:
  - `ANDROID_KEYSTORE_BASE64` (`base64 -w0 android/upload-keystore.jks`)
  - `ANDROID_KEYSTORE_PASSWORD`
  - `ANDROID_KEY_ALIAS` (defaults to `upload`)
  - `ANDROID_KEY_PASSWORD`
- Verify a signed build locally:

  ```bash
  flutter build appbundle --release
  keytool -printcert -jarfile build/app/outputs/bundle/release/app-release.aab
  ```

  The certificate owner must not be `CN=Android Debug`.

## Accessibility declaration (the big one)

Play requires a Permissions Declaration Form for AccessibilityService use.
Suggested framing:

> jhappto is a user-configured self-commitment tool. The user explicitly
> selects which food-delivery apps to monitor. The AccessibilityService reads
> only `event.packageName` (window-content retrieval is disabled) to know when
> a guarded app comes to the foreground. It then shows a full-screen reminder
> that the user can dismiss with one tap. Nothing runs autonomously, no data is
> collected or transmitted, and the service can be disabled at any time.

Also required:

- [x] Standalone prominent disclosure with explicit affirmative consent
      (`lib/screens/disclosure_screen.dart`).
- [ ] Public privacy policy URL (host `web/privacy.html` or use `PRIVACY.md`).
- [ ] In-app link to the policy (Settings → Privacy & about).
- [ ] Data safety form: **no data collected, no data shared**.
- [ ] Screenshot of the disclosure screen for the declaration form.

## Store listing assets

- [x] App icon 512×512 — `store/icon_512.png`
- [x] Feature graphic 1024×500 — `store/feature_graphic.png`
- [ ] Phone screenshots (capture on a device):
  1. disclosure/consent screen
  2. onboarding permission steps
  3. guarded-app picker
  4. warning screen
  5. home stats
  6. analytics with heatmap
- [ ] Short description, full description, content rating questionnaire.

Suggested short description:

> A full-screen reality check the moment you open a food delivery app. Offline,
> private, and entirely under your control.

## Final media

The committed video/SFX are generated placeholders (three graded 9:16 clips
and three impact tones). Replace them with final art before publishing. Keep
each `assets/media/slap_video_*.mp4` under 5 MB and the SFX under 500 KB.

## Build and test

- [ ] `flutter analyze`
- [ ] `flutter test`
- [ ] `cd android && ./gradlew connectedDebugAndroidTest`
- [ ] `flutter build appbundle --release`
- [ ] Install the release build on a physical device.
- [ ] Verify all of these on Pixel, Samsung, Xiaomi, and OnePlus:
  - Accessibility + overlay onboarding
  - intercept of a real guarded app
  - dismiss → launcher
  - bypass → app opens and cooldown counts down
  - devices locked/screen-off behavior
  - daily nudge after reboot
  - manual package guard

## Target API

`targetSdk 36` is required for new submissions from 2026-08-31. The project is
already on 36.
