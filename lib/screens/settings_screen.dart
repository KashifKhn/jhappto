import 'package:material_ui/material_ui.dart';

import '../services/permission_service.dart';
import '../services/settings_service.dart';
import '../services/target_apps_service.dart';
import 'onboarding_screen.dart';
import 'privacy_screen.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen>
    with WidgetsBindingObserver {
  AppSettings? _settings;
  bool _batteryOkay = true;
  bool _notificationsOkay = true;
  int _interceptCount = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _load();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _load();
    }
  }

  Future<void> _load() async {
    var settings = await SettingsService.load();
    final results = await Future.wait([
      PermissionService.isIgnoringBatteryOptimizations(),
      PermissionService.canPostNotifications(),
      TargetAppsService.getInterceptCount(),
    ]);
    final count = results[2] as int;

    // Spicy roasts are an earned reward. If stats were reset, fall back to the
    // classic pack instead of leaving a locked option selected.
    if (count < 10 && settings.roastPack == RoastPack.spicy) {
      settings = settings.copyWith(roastPack: RoastPack.classic);
      await SettingsService.save(settings);
    }

    if (!mounted) {
      return;
    }
    setState(() {
      _settings = settings;
      _batteryOkay = results[0] as bool;
      _notificationsOkay = results[1] as bool;
      _interceptCount = count;
    });
  }

  Future<void> _save(AppSettings settings) async {
    if (mounted) {
      setState(() => _settings = settings);
    }
    await SettingsService.save(settings);
  }

  Future<void> _toggleNudge(bool enabled) async {
    final settings = _settings;
    if (settings == null) {
      return;
    }
    if (enabled) {
      await PermissionService.requestPostNotifications();
    }
    await PermissionService.setDailyNudge(
      enabled: enabled,
      hour: settings.nudgeHour,
      minute: settings.nudgeMinute,
    );
    await _save(settings.copyWith(nudgeEnabled: enabled));

    final canPost = await PermissionService.canPostNotifications();
    if (!mounted) {
      return;
    }
    setState(() => _notificationsOkay = canPost);
    if (enabled && !canPost) {
      _snack(
          'Allow notifications for jhappto in system settings to see the nudge.');
    }
  }

  Future<void> _pickTime() async {
    final settings = _settings;
    if (settings == null) {
      return;
    }
    final picked = await showTimePicker(
      context: context,
      initialTime:
          TimeOfDay(hour: settings.nudgeHour, minute: settings.nudgeMinute),
    );
    if (picked == null || !mounted) {
      return;
    }
    final updated =
        settings.copyWith(nudgeHour: picked.hour, nudgeMinute: picked.minute);
    await _save(updated);
    if (updated.nudgeEnabled) {
      await PermissionService.setDailyNudge(
        enabled: true,
        hour: updated.nudgeHour,
        minute: updated.nudgeMinute,
      );
    }
  }

  void _snack(String message) {
    if (!mounted) {
      return;
    }
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  void _showHelp() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: const Color(0xFF141414),
      isScrollControlled: true,
      builder: (context) {
        return SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(22, 22, 22, 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'How protection works',
                  style: TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 14),
                const Text(
                  '1. Android Accessibility tells jhappto which app just came to '
                  'the foreground. Only the package name is read.\n\n'
                  '2. If it is one of your guarded apps and no bypass is active, '
                  'the warning screen opens over it.\n\n'
                  '3. Dismissing sends you home. The bypass starts a cooldown so '
                  'the app can open normally for a while.\n\n'
                  'Disable anytime: Android Settings → Accessibility → jhappto '
                  'Food Guard, or uninstall the app. Nothing is locked permanently.',
                  style: TextStyle(
                      color: Color(0xFF999999), fontSize: 14, height: 1.55),
                ),
                const SizedBox(height: 18),
                const Text(
                  'If intercepts stop on Xiaomi, OPPO, vivo, or Samsung:',
                  style: TextStyle(
                      color: Colors.white,
                      fontSize: 14,
                      fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Allow jhappto to autostart, disable battery optimization for '
                  'it, and lock it in the recent-apps screen. Aggressive OEM '
                  'battery managers kill Accessibility services.',
                  style: TextStyle(
                      color: Color(0xFF888888), fontSize: 13, height: 1.5),
                ),
                const SizedBox(height: 18),
                ElevatedButton(
                  onPressed: () {
                    Navigator.pop(context);
                    PermissionService.triggerTestWarning();
                  },
                  child: const Text('Preview the warning'),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final settings = _settings;
    if (settings == null) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Settings'),
        backgroundColor: const Color(0xFF0E0E0E),
        surfaceTintColor: Colors.transparent,
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 36),
        children: [
          const _SectionHeading('Deterrent'),
          SwitchListTile(
            value: settings.soundEnabled,
            onChanged: (v) => _save(settings.copyWith(soundEnabled: v)),
            title: const Text('Impact sound'),
            subtitle:
                const Text('Plays on the alarm stream with transient focus.'),
            contentPadding: const EdgeInsets.symmetric(horizontal: 8),
          ),
          SwitchListTile(
            value: settings.videoEnabled,
            onChanged: (v) => _save(settings.copyWith(videoEnabled: v)),
            title: const Text('Slap video'),
            subtitle: const Text('Turn off for a calm gradient warning.'),
            contentPadding: const EdgeInsets.symmetric(horizontal: 8),
          ),
          ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 8),
            title: const Text('Intensity'),
            subtitle: SizedBox(
              height: 52,
              child: Align(
                alignment: Alignment.centerLeft,
                child: _IntensityControl(
                  settings: settings,
                  onChanged: (intensity) =>
                      _save(settings.copyWith(intensity: intensity)),
                ),
              ),
            ),
          ),
          ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 8),
            title: const Text('Roast pack'),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 6),
                _RoastControl(
                  settings: settings,
                  unlocked: _interceptCount >= 10,
                  onChanged: (pack) =>
                      _save(settings.copyWith(roastPack: pack)),
                ),
                const SizedBox(height: 4),
                Text(
                  _interceptCount >= 10
                      ? 'Spicy is unlocked. No mercy.'
                      : 'Spicy unlocks at 10 interceptions ($_interceptCount/10).',
                  style:
                      const TextStyle(color: Color(0xFF555555), fontSize: 12),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            child: DropdownButtonFormField<int>(
              initialValue: settings.cooldownMinutes,
              decoration: const InputDecoration(
                labelText: 'Bypass cooldown',
                border: OutlineInputBorder(),
              ),
              items: const [5, 15, 30, 60]
                  .map((m) =>
                      DropdownMenuItem(value: m, child: Text('$m minutes')))
                  .toList(),
              onChanged: (value) {
                if (value != null) {
                  _save(settings.copyWith(cooldownMinutes: value));
                }
              },
            ),
          ),
          const SizedBox(height: 12),
          const _SectionHeading('Daily nudge'),
          SwitchListTile(
            value: settings.nudgeEnabled,
            onChanged: _toggleNudge,
            title: const Text('Remind me once a day'),
            subtitle: const Text('A local notification. No server involved.'),
            contentPadding: const EdgeInsets.symmetric(horizontal: 8),
          ),
          if (settings.nudgeEnabled) ...[
            ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 8),
              title: const Text('Nudge time'),
              trailing: Text(
                TimeOfDay(
                        hour: settings.nudgeHour, minute: settings.nudgeMinute)
                    .format(context),
                style: const TextStyle(
                    color: Color(0xFFE84B2B), fontWeight: FontWeight.w600),
              ),
              onTap: _pickTime,
            ),
            if (!_notificationsOkay)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: TextButton(
                  onPressed: PermissionService.openNotificationSettings,
                  style: TextButton.styleFrom(padding: EdgeInsets.zero),
                  child: const Text(
                      'Notifications are blocked - open system settings'),
                ),
              ),
          ],
          const SizedBox(height: 12),
          const _SectionHeading('Watchdog'),
          if (!_batteryOkay)
            const ListTile(
              contentPadding: EdgeInsets.symmetric(horizontal: 8),
              leading:
                  Icon(Icons.battery_alert_outlined, color: Color(0xFFF5A623)),
              title: Text('Battery optimization is on'),
              subtitle:
                  Text('OEMs may kill the watchdog. Allow background use.'),
              trailing: TextButton(
                onPressed: PermissionService.openBatteryOptimizationSettings,
                child: Text('Fix'),
              ),
            ),
          const ListTile(
            contentPadding: EdgeInsets.symmetric(horizontal: 8),
            leading: Icon(Icons.play_circle_outline_rounded,
                color: Color(0xFFE84B2B)),
            title: Text('Preview the warning'),
            subtitle: Text('See exactly what a guarded app triggers.'),
            onTap: PermissionService.triggerTestWarning,
          ),
          ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 8),
            leading:
                const Icon(Icons.menu_book_outlined, color: Color(0xFFE84B2B)),
            title: const Text('How protection works'),
            subtitle: const Text('Including how to turn it off and OEM hints.'),
            onTap: _showHelp,
          ),
          ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 8),
            leading:
                const Icon(Icons.restart_alt_rounded, color: Color(0xFFE84B2B)),
            title: const Text('Run setup again'),
            subtitle: const Text('Re-check permissions and onboarding.'),
            onTap: () {
              Navigator.of(context).pushReplacement(
                MaterialPageRoute(builder: (_) => const OnboardingScreen()),
              );
            },
          ),
          const SizedBox(height: 12),
          const _SectionHeading('About'),
          ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 8),
            leading: const Icon(Icons.privacy_tip_outlined,
                color: Color(0xFFE84B2B)),
            title: const Text('Privacy & about'),
            subtitle: const Text('What is stored, and what is never accessed.'),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const PrivacyScreen()),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _IntensityControl extends StatelessWidget {
  final AppSettings settings;
  final ValueChanged<DeterrentIntensity> onChanged;

  const _IntensityControl({required this.settings, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return SegmentedButton<DeterrentIntensity>(
      segments: const [
        ButtonSegment(
            value: DeterrentIntensity.fullScreen, label: Text('Full')),
        ButtonSegment(value: DeterrentIntensity.gentle, label: Text('Gentle')),
      ],
      selected: {settings.intensity},
      showSelectedIcon: false,
      onSelectionChanged: (selection) => onChanged(selection.first),
    );
  }
}

class _RoastControl extends StatelessWidget {
  final AppSettings settings;
  final bool unlocked;
  final ValueChanged<RoastPack> onChanged;

  const _RoastControl({
    required this.settings,
    required this.unlocked,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return SegmentedButton<RoastPack>(
      segments: [
        const ButtonSegment(value: RoastPack.classic, label: Text('Classic')),
        ButtonSegment(
          value: RoastPack.spicy,
          label: const Text('Spicy'),
          enabled: unlocked,
        ),
      ],
      selected: {unlocked ? settings.roastPack : RoastPack.classic},
      showSelectedIcon: false,
      onSelectionChanged: (selection) => onChanged(selection.first),
    );
  }
}

class _SectionHeading extends StatelessWidget {
  final String label;

  const _SectionHeading(this.label);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 16, 8, 6),
      child: Semantics(
        header: true,
        child: Text(
          label.toUpperCase(),
          style: const TextStyle(
            color: Color(0xFF555555),
            fontSize: 11,
            fontWeight: FontWeight.w700,
            letterSpacing: 1.1,
          ),
        ),
      ),
    );
  }
}
