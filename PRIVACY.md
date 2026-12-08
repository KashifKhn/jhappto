# jhappto Privacy Policy

**Effective date:** 2026-12-06

jhappto is an Android-only, offline self-control tool. It does not have an
account system, a backend, analytics, advertising, or an internet permission.

## Data we collect

**None.** jhappto does not collect, transmit, sell, or share personal data.
There is no network access in the app, so no data can leave your device.

## Data stored on your device

The app stores the following in Android private app storage
(`SharedPreferences`):

- package names of the apps you choose to guard;
- the number of interceptions, timestamps used for streaks, and the install date;
- your settings (sound, video, intensity, bypass length, daily nudge);
- the current bypass cooldown;
- whether you accepted the in-app disclosure.

This data is removed when you reset your stats or uninstall the app.

## Permissions and why they are used

### Accessibility

Android provides the package name of the foreground app through the
Accessibility API. jhappto reads **only the package name** to detect when a
guarded app opens. Its service configuration sets
`android:canRetrieveWindowContent="false"`, so the app cannot read screen
content, text fields, messages, passwords, or notifications.

### Display over other apps (`SYSTEM_ALERT_WINDOW`)

Android blocks background apps from launching full-screen activities. This
permission is the exemption that lets jhappto show its warning over the app you
opened. It is used only for that warning screen.

### Notifications (optional)

If you enable the daily nudge, jhappto schedules a local reminder with Android
`AlarmManager`. No push service or server is involved. You can disable it in
jhappto settings or Android notification settings.

### Boot completed (optional)

Used only to re-arm the daily nudge after a reboot.

## Children

jhappto is not directed at children and collects no data from anyone.

## Changes

If this policy changes, the updated version will be published at this URL and
in the app's repository.

## Contact

Open an issue at <https://github.com/KashifKhn/jhappto/issues>.
