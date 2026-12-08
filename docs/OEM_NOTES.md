# OEM reliability notes

Accessibility services are a normal Android API, but several manufacturers kill
background services aggressively. If interception stops working on a specific
phone, work through this list with the user.

## Samsung (One UI)

- Settings → Battery → Background usage limits → remove jhappto from
  "Sleeping apps" / "Deep sleeping apps".
- App info → Battery → set to **Unrestricted**.
- Device care → Battery → ensure the accessibility service is not auto-disabled.

## Xiaomi / Redmi (MIUI / HyperOS)

- Settings → Apps → Manage apps → jhappto → Autostart: **ON**.
- Battery saver → No restrictions.
- Lock jhappto in the recent-apps screen.
- Settings → Accessibility → downloaded services; re-enable after MIUI updates.

## OPPO / Realme / OnePlus (ColorOS / OxygenOS)

- App info → Battery → Allow background activity.
- Startup manager → allow jhappto.
- Recent apps → lock jhappto.

## vivo / iQOO (Funtouch / OriginOS)

- App info → Battery → High background power consumption: allow.
- Auto-start manager: allow.

## Huawei / Honor (EMUI / MagicOS)

- Battery → App launch → manage manually, enable all toggles.
- Protected apps: add jhappto.

## In-app support

- Home shows "Watchdog stopped responding" when the accessibility service has
  not written its 30-second heartbeat recently.
- Home shows a battery-optimization row when jhappto is not exempt.
- Settings → How protection works contains a short version of these steps.
