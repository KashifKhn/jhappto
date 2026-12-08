# jhappto

Humorous productivity/health app that intercepts food delivery app launches on
Android and shows a full-screen deterrent flow (video + SFX + cooldown).

## What it does

- Watches selected target apps (Foodpanda, UberEats, etc.) via `AccessibilityService`
- Intercepts launch in near real-time and opens `WarningActivity` through the
  separate `warningMain` Flutter entrypoint
- Plays an impact SFX on the alarm stream with transient audio focus
- Offers two actions: dismiss now or start a configurable bypass cooldown
- Tracks interceptions, streaks, a 28-day heatmap, and local-currency savings
- Renders a shareable stats card locally (PNG via FileProvider; nothing uploaded)
- Supports a 5/15/30/60-minute bypass, sound/video/intensity settings, classic
  or unlocked "spicy" roast packs, an optional daily local notification, and
  manual package entry (with an optional display label) for apps that are not
  in the built-in list

## Tech stack

- Flutter (UI and configuration screens)
- Kotlin Android services/activities (watchdog + intercept path)
- SharedPreferences bridge (Flutter writes, Kotlin reads directly)
- No network permission, no analytics, no account

## Project structure

- `lib/main.dart` — app shell, disclosure gate, onboarding/home routing, and the
  `warningMain` entrypoint (must stay here — the embedding resolves activity
  entrypoints against the root library only)
- `lib/screens/` — disclosure, onboarding, home, app picker, warning, analytics,
  settings, privacy
- `lib/services/` — permissions, targets, warning channel, settings, stats,
  disclosure, currency
- `android/app/src/main/kotlin/dev/kashifkhan/jhappto/` — native Android classes
  (`Prefs.kt`, `JhapptoAccessibilityService.kt`, `WarningActivity.kt`,
  `NudgeReceiver.kt`, `BootReceiver.kt`, `Logs.kt`)
- `android/app/src/main/res/xml/accessibility_service_config.xml` — service config
- `docs/PLAY_STORE_CHECKLIST.md`, `docs/OEM_NOTES.md` — release and device notes
- `PRIVACY.md`, `web/privacy.html` — public privacy policy
- `store/` — 512 icon and 1024×500 feature graphic
- `web/` — static marketing site with a playable warning demo, roast generator,
  guilt calculator, and privacy page (deployed separately; not part of the APK)
  - SEO/AEO: canonical + Open Graph + Twitter cards, JSON-LD (`WebSite`,
    `Organization`, `MobileApplication`, `FAQPage`, `HowTo`), `sitemap.xml`,
    `robots.txt`, `llms.txt`, web manifest, and a playful `404.html`
  - Canonical domain: `https://jhappto.kashifkhan.dev`

## Web deployment

- Live site: `https://jhappto.kashifkhan.dev`
- Vercel project: `jhappto`, root directory `web`, production branch `main`
- Vercel Git integration is connected to `KashifKhn/jhappto`; pushes that
  touch `web/` trigger a production deployment.
- `.github/workflows/deploy-web.yml` waits until the live files match the
  commit, validates SEO/AEO assets, packages a production-only zip, and creates
  or updates a GitHub release.
- Web version lives in `web/VERSION`; release tag is `web-v<version>`.
- Release assets: `jhappto-web-<version>.zip` and `SHA256SUMS.txt`.
- Set the optional `REPO_ADMIN_TOKEN` repository secret if CI should also
  refresh the repo description, homepage, and topics with `gh`.
- Repository description, homepage, and topics are already set with `gh`.

## Requirements

- Flutter 3.44+ / Dart 3.12+
- Android SDK + NDK `28.2.13676358`
- Real Android device required — Accessibility is unreliable on emulators

## Run locally

```bash
flutter pub get
flutter run --debug
```

## First launch

1. Read and accept the standalone **prominent disclosure** (required for Play).
2. Enable **Accessibility** for **jhappto Food Guard**.
3. Allow **Display over other apps**.
4. In **Guarded apps**, toggle target food apps ON (or add a package manually).
5. Optionally tap **Preview the warning** to verify the deterrent.

## Permissions

Both core permissions are required. The app cannot function without either.

- **Accessibility** — detects which app moved to the foreground. Only package
  names are read; screen content is never accessed
  (`canRetrieveWindowContent="false"`).
- **Display over other apps** — an `AccessibilityService` is *not* exempt from
  background-activity-launch restrictions. `SYSTEM_ALERT_WINDOW` is the
  exemption that lets `WarningActivity` start over another app. Without it the
  intercept is detected and then silently dropped.

Optional: **Notifications** for the daily nudge, and **Boot completed** to
re-arm that nudge after a reboot.

## Settings

- Impact sound on/off, slap video on/off, Full/Gentle intensity
- Bypass cooldown 5/15/30/60 minutes
- Daily local nudge with a time picker
- Battery-optimization status and OEM guidance
- Preview warning, re-run setup, privacy/about

## Package visibility

`QUERY_ALL_PACKAGES` is not permitted for this use case under Play policy, so
the app declares an explicit `<queries>` list instead — currently 57 packages
covering global delivery platforms and regional/fast-food ordering apps across
Pakistan, India, US, UK/EU, SEA, Middle East, LATAM, ANZ, Canada and East Asia.

Adding a new food app means updating **both**:

- `android/app/src/main/AndroidManifest.xml` (`<queries>`)
- `MainActivity.KNOWN_FOOD_APPS`

`test/food_apps_sync_test.dart` fails the build if the two drift. Verify any
new package resolves before adding it — a wrong id fails silently:

```bash
curl -s -o /dev/null -w "%{http_code}\n" \
  "https://play.google.com/store/apps/details?id=<package>"
```

Interception itself is unaffected by this list — `event.packageName` is not
visibility-filtered. The list only determines what the picker can show; use
**Add a package manually** for anything missing.

## Data contract

Android's `shared_preferences` plugin writes keys with a `flutter.` prefix:

- `flutter.jhappto_target_packages` — JSON array of guarded packages
- `flutter.jhappto_cooldown_until` — epoch millis
- `flutter.jhappto_intercept_count` — count (`long`)
- `flutter.jhappto_intercept_history` — JSON array of interception timestamps
- `flutter.jhappto_first_install_ms` / `flutter.jhappto_heartbeat_ms`
- settings and nudge keys (see `Prefs.kt`)

Dart constants live in `lib/services/prefs_keys.dart`.
`test/prefs_contract_test.dart` keeps both sides in sync.

## Test intercept

1. Leave jhappto
2. Open a guarded food app
3. Warning screen should appear quickly

If nothing appears, check whether the launch was blocked:

```bash
adb logcat -s ActivityTaskManager JhapptoWatchdog WarningActivity
```

Use Home → **Preview the warning** to test without a delivery app. Home shows
**Watchdog stopped responding** when the service's 30-second heartbeat is stale,
and warns when battery optimization is on.

## Testing

```bash
flutter analyze
flutter test                 # unit, widget, golden
flutter test integration_test -d <device-id>   # device-only smoke test
cd android && ./gradlew connectedDebugAndroidTest   # native instrumentation
```

## Media assets

Three graded 9:16 clips and three impact tones are committed as generated
placeholders so the app runs before final art exists. Replace in place — no code
changes needed:

- `assets/media/slap_video_1.mp4`, `_2`, `_3` — portrait (9:16), under 5 MB each
- `assets/audio/slap_sfx_1.mp3`, `_2`, `_3` — under 500 KB each, start on impact

The warning screen degrades gracefully if media is missing or corrupt, always
shows its buttons within ~3 seconds, and mutes video audio so the SFX never
overlaps. Reduced-motion users get the static gradient and a shorter delay.

## Release build

A development upload keystore and `android/key.properties` already exist locally
(both git-ignored). **Back them up and replace them with your own before a real
release.** `android/key.properties.example` documents the expected fields.

```bash
flutter build appbundle --release
```

Note: do not pass `--no-pub` when `integration_test` is in `dev_dependencies`;
the release build needs to regenerate the plugin registrant without dev-only
plugins. Without `key.properties` the build falls back to debug signing, which
Play rejects.

CI lives in `.github/workflows/ci.yml` and reads:

- `ANDROID_KEYSTORE_BASE64`
- `ANDROID_KEYSTORE_PASSWORD`
- `ANDROID_KEY_ALIAS`
- `ANDROID_KEY_PASSWORD`

Release builds are minified — `proguard-rules.pro` keeps the accessibility
service and all activities, since stripping them breaks the app silently.

## Play Store notes

See `docs/PLAY_STORE_CHECKLIST.md` for the declaration text, data-safety
answers, assets, and the physical-device test matrix.

- `targetSdk 36` is required for new submissions from 2026-08-31
- AccessibilityService use requires a Permission Declaration Form plus a
  prominent in-app disclosure that is not bundled with other disclosures and
  does not live only in the privacy policy
- The deterrent is framed as a user-configured, opt-in self-commitment tool:
  the user picks their own apps, one tap dismisses, nothing runs autonomously

## OEM reliability

Samsung, Xiaomi, OPPO, vivo, and Huawei aggressively kill background services.
`docs/OEM_NOTES.md` has per-OEM steps. In-app Home detects a stale watchdog
heartbeat and a missing battery exemption.

## Known limits

- Android-only by design (iOS does not expose the needed APIs)
- Back is trapped on the warning screen; Home and Recents always escape
- Streaks and daily averages are based on interception timestamps captured after
  this version; older installs may show a count without historical days
- Work-profile / multi-user interception is not specifically handled
- Final video/SFX art and Play screenshots are still placeholders to replace

## Troubleshooting

- Intercept not firing: confirm Accessibility ON **and** overlay allowed
- Warning not showing: confirm `WarningActivity.getDartEntrypointFunctionName()`
  returns `warningMain`
- App missing from picker: add it to both lists, or use manual package entry
- Intercepts stop after a while: allow autostart / disable battery optimization

## License

Private/internal use unless a license file is added.
