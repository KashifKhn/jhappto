# Play Store release checklist

## Signing

- A development upload keystore was generated at `android/upload-keystore.jks`
  with credentials in `android/key.properties` (both git-ignored).
- `android/key.properties.example` documents the expected fields.
- **Back up that keystore and password now.** Losing it means you cannot update
  the app under the same listing. For a real release, regenerate your own
  keystore and replace the values.
- Release CI requires these repository secrets:
  - `ANDROID_KEYSTORE_BASE64` (`base64 -w0 android/upload-keystore.jks`)
  - `ANDROID_KEYSTORE_PASSWORD`
  - `ANDROID_KEY_ALIAS`
  - `ANDROID_KEY_PASSWORD`
- Optional Google Play upload: `PLAY_SERVICE_ACCOUNT_JSON` (Play Developer API
  service account). Defaults to `internal` track / `draft` status so Play
  production promotion stays manual; override with repository variables
  `PLAY_TRACK` and `PLAY_STATUS`.
- Production releases trigger on a `vX.Y.Z` tag alone: the workflow sets
  `versionName` from the tag and derives `versionCode` as
  `X * 1000000 + Y * 1000 + Z` (must be newer than the previous tag).
- The release job runs in the protected `production` GitHub Environment with a
  required reviewer, and `v*` tags are protected by a repository ruleset.
- Signing secrets are used only by the release workflow, never by normal CI.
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

- [ ] Verify that the cartoon slap lands in sync with the sound and the Urdu
  punchline finishes in the warning preview on a physical device.
- [ ] Verify the sound toggle mutes the clip and the audio-only fallback.

## Build and test

- [ ] `flutter analyze`
- [ ] `flutter test`
- [ ] `cd android && ./gradlew connectedDebugAndroidTest`
- [ ] `flutter build appbundle --release`
- [ ] Install the release build on a physical device.
- [ ] Verify all of these on Pixel, Samsung, Xiaomi, and OnePlus:
  - Accessibility + overlay onboarding
  - intercept of a real guarded app **while jhappto is backgrounded or swiped
    away** (the warning must draw as an overlay, not wait on an activity)
  - dismiss → launcher
  - bypass → app opens and cooldown counts down
  - Home/Recents closes the warning overlay
  - devices locked/screen-off behavior
  - daily nudge after reboot
  - manual package guard

## Target API

`targetSdk 36` is required for new submissions from 2026-08-31. The project is
already on 36.
