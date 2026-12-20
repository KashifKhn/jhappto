import 'package:material_ui/material_ui.dart';

import '../services/currency_service.dart';
import '../services/permission_service.dart';
import '../services/stats_service.dart';
import '../services/target_apps_service.dart';
import 'analytics_screen.dart';
import 'app_picker_screen.dart';
import 'settings_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with WidgetsBindingObserver {
  bool _serviceEnabled = false;
  bool _overlayAllowed = false;
  bool _batteryOkay = true;
  bool _heartbeatStale = false;
  int _targetCount = 0;
  StatsSnapshot _stats = const StatsSnapshot(
    count: 0,
    todayCount: 0,
    weekCount: 0,
    streak: 0,
    bestStreak: 0,
    daysSinceInstall: 1,
    daysSinceLast: -1,
    dailyAverage: 0,
  );
  DateTime? _cooldownExpiry;
  Money _money = CurrencyService.fallback;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _refresh();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _refresh();
    }
  }

  Future<void> _refresh() async {
    final money = await CurrencyService.resolve();
    final known = await PermissionService.getKnownFoodApps();
    await TargetAppsService.seedDefaultTargets(
      known.map((app) => app.packageName),
    );
    final results = await Future.wait<Object?>([
      PermissionService.isAccessibilityServiceEnabled(),
      PermissionService.canDrawOverlays(),
      PermissionService.isIgnoringBatteryOptimizations(),
      TargetAppsService.getTargetPackages(),
      TargetAppsService.getCooldownExpiry(),
      TargetAppsService.getHeartbeat(),
      StatsService.snapshot(),
    ]);
    if (!mounted) {
      return;
    }
    final serviceEnabled = results[0] as bool;
    final heartbeat = results[5] as DateTime?;
    setState(() {
      _serviceEnabled = serviceEnabled;
      _overlayAllowed = results[1] as bool;
      _batteryOkay = results[2] as bool;
      _targetCount = (results[3] as Set).length;
      _cooldownExpiry = results[4] as DateTime?;
      _stats = results[6] as StatsSnapshot;
      _money = money;
      _heartbeatStale = serviceEnabled &&
          heartbeat != null &&
          DateTime.now().difference(heartbeat) > const Duration(seconds: 90);
    });
  }

  Future<void> _openPicker() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const AppPickerScreen()),
    );
    _refresh();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _refresh,
          color: theme.colorScheme.primary,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
            children: [
              Row(
                children: [
                  Text('jhappto', style: theme.textTheme.titleLarge),
                  const Spacer(),
                  IconButton(
                    tooltip: 'Refresh',
                    icon: const Icon(Icons.refresh_rounded, size: 20),
                    color: const Color(0xFF444444),
                    onPressed: _refresh,
                  ),
                  IconButton(
                    tooltip: 'Settings',
                    icon: const Icon(Icons.settings_outlined, size: 20),
                    color: const Color(0xFF666666),
                    onPressed: () async {
                      await Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) => const SettingsScreen()),
                      );
                      _refresh();
                    },
                  ),
                ],
              ),
              const SizedBox(height: 20),
              _StatusCard(
                serviceEnabled: _serviceEnabled,
                overlayAllowed: _overlayAllowed,
                batteryOkay: _batteryOkay,
                heartbeatStale: _heartbeatStale,
                onFixService: PermissionService.openAccessibilitySettings,
                onFixOverlay: PermissionService.openOverlaySettings,
                onFixBattery: PermissionService.requestIgnoreBatteryOptimizations,
              ),
              const SizedBox(height: 12),
              if (_targetCount == 0) ...[
                _SetupBanner(onTap: _openPicker),
                const SizedBox(height: 12),
              ],
              if (_cooldownExpiry != null) ...[
                _CooldownBanner(expiry: _cooldownExpiry!),
                const SizedBox(height: 12),
              ],
              _StatsRow(stats: _stats, money: _money),
              const SizedBox(height: 8),
              Text(
                'Today: ${_stats.todayCount} · This week: ${_stats.weekCount} · '
                'Best streak: ${_stats.bestStreak} '
                'day${_stats.bestStreak == 1 ? '' : 's'}',
                textAlign: TextAlign.center,
                style: const TextStyle(color: Color(0xFF555555), fontSize: 12),
              ),
              const SizedBox(height: 20),
              _ActionTile(
                icon: Icons.shield_outlined,
                label: 'Guarded apps',
                subtitle:
                    '$_targetCount app${_targetCount == 1 ? '' : 's'} selected',
                onTap: _openPicker,
              ),
              const SizedBox(height: 10),
              _ActionTile(
                icon: Icons.bar_chart_rounded,
                label: 'Guilt analytics',
                subtitle:
                    '${_stats.count} interception${_stats.count == 1 ? '' : 's'} logged',
                onTap: () async {
                  await Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const AnalyticsScreen()),
                  );
                  _refresh();
                },
              ),
              const SizedBox(height: 10),
              const _ActionTile(
                icon: Icons.play_circle_outline_rounded,
                label: 'Preview the warning',
                subtitle: 'See the deterrent without opening a delivery app',
                onTap: PermissionService.triggerTestWarning,
              ),
              const SizedBox(height: 32),
              Center(
                child: Text('Mom is watching. 👁',
                    style: theme.textTheme.bodyMedium),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatusCard extends StatelessWidget {
  final bool serviceEnabled;
  final bool overlayAllowed;
  final bool batteryOkay;
  final bool heartbeatStale;
  final VoidCallback onFixService;
  final VoidCallback onFixOverlay;
  final VoidCallback onFixBattery;

  const _StatusCard({
    required this.serviceEnabled,
    required this.overlayAllowed,
    required this.batteryOkay,
    required this.heartbeatStale,
    required this.onFixService,
    required this.onFixOverlay,
    required this.onFixBattery,
  });

  @override
  Widget build(BuildContext context) {
    final allGood = serviceEnabled && overlayAllowed && !heartbeatStale;
    final color = allGood ? const Color(0xFF3DDC84) : const Color(0xFFE84B2B);

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFF141414),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Column(
        children: [
          _StatusRow(
            icon: allGood ? Icons.security : Icons.security_update_warning,
            iconColor: color,
            label: allGood ? 'Watchdog active' : 'Watchdog degraded',
            ok: allGood,
          ),
          if (!serviceEnabled) ...[
            const Divider(color: Color(0xFF222222), height: 20),
            _StatusRow(
              icon: Icons.accessibility_new_rounded,
              iconColor: const Color(0xFFE84B2B),
              label: 'Accessibility not enabled',
              ok: false,
              action: ('Fix', onFixService),
            ),
          ],
          if (!overlayAllowed) ...[
            const Divider(color: Color(0xFF222222), height: 20),
            _StatusRow(
              icon: Icons.layers_outlined,
              iconColor: const Color(0xFFE84B2B),
              label: 'Display over apps blocked',
              ok: false,
              action: ('Allow', onFixOverlay),
            ),
          ],
          if (heartbeatStale) ...[
            const Divider(color: Color(0xFF222222), height: 20),
            _StatusRow(
              icon: Icons.monitor_heart_outlined,
              iconColor: const Color(0xFFE84B2B),
              label: 'Watchdog stopped responding',
              ok: false,
              action: ('Fix', onFixService),
            ),
          ],
          if (!batteryOkay) ...[
            const Divider(color: Color(0xFF222222), height: 20),
            _StatusRow(
              icon: Icons.battery_alert_outlined,
              iconColor: const Color(0xFFF5A623),
              label: 'Battery optimization may kill it',
              ok: false,
              action: ('Allow', onFixBattery),
            ),
          ],
        ],
      ),
    );
  }
}

class _StatusRow extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String label;
  final bool ok;
  final (String, VoidCallback)? action;

  const _StatusRow({
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.ok,
    this.action,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, color: iconColor, size: 20),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            label,
            style: const TextStyle(
                color: Colors.white, fontSize: 14, fontWeight: FontWeight.w500),
          ),
        ),
        if (action != null)
          TextButton(
            onPressed: action!.$2,
            style: TextButton.styleFrom(
              foregroundColor: const Color(0xFFE84B2B),
              padding: EdgeInsets.zero,
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: Text(
              action!.$1,
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
            ),
          ),
      ],
    );
  }
}

class _SetupBanner extends StatelessWidget {
  final VoidCallback onTap;

  const _SetupBanner({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xFFE84B2B).withValues(alpha: 0.12),
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: const Padding(
          padding: EdgeInsets.all(16),
          child: Row(
            children: [
              Icon(Icons.add_task_rounded, color: Color(0xFFE84B2B)),
              SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Guard at least one app',
                      style: TextStyle(
                          color: Colors.white,
                          fontSize: 15,
                          fontWeight: FontWeight.w600),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Protection does nothing until you pick a target. Tap to choose.',
                      style: TextStyle(color: Color(0xFFAAAAAA), fontSize: 13),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right_rounded, color: Color(0xFFE84B2B)),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatsRow extends StatelessWidget {
  final StatsSnapshot stats;
  final Money money;

  const _StatsRow({required this.stats, required this.money});

  @override
  Widget build(BuildContext context) {
    final saved = money.format(stats.count * money.avgOrder);
    return Row(
      children: [
        _StatChip(
            value: '${stats.count}',
            label: 'slaps',
            semantics: '${stats.count} interceptions'),
        const SizedBox(width: 10),
        _StatChip(
            value: saved, label: 'saved', semantics: '$saved estimated saved'),
        const SizedBox(width: 10),
        _StatChip(
          value: stats.streak > 0 ? '${stats.streak}🔥' : '🆕',
          label: stats.streak > 0 ? 'day streak' : 'new',
          semantics:
              stats.streak > 0 ? '${stats.streak} day streak' : 'No streak yet',
        ),
      ],
    );
  }
}

class _StatChip extends StatelessWidget {
  final String value;
  final String label;
  final String semantics;

  const _StatChip(
      {required this.value, required this.label, required this.semantics});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Semantics(
        label: semantics,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 14),
          decoration: BoxDecoration(
            color: const Color(0xFF141414),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    value,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 2),
              Text(
                label,
                style: const TextStyle(
                  fontSize: 12,
                  color: Color(0xFF555555),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CooldownBanner extends StatefulWidget {
  final DateTime expiry;

  const _CooldownBanner({required this.expiry});

  @override
  State<_CooldownBanner> createState() => _CooldownBannerState();
}

class _CooldownBannerState extends State<_CooldownBanner> {
  late Duration _remaining;

  @override
  void initState() {
    super.initState();
    _remaining = widget.expiry.difference(DateTime.now());
    _tick();
  }

  void _tick() {
    if (!mounted) {
      return;
    }
    final remaining = widget.expiry.difference(DateTime.now());
    setState(() => _remaining = remaining);
    if (remaining.isNegative) {
      return;
    }
    Future.delayed(const Duration(seconds: 1), _tick);
  }

  @override
  Widget build(BuildContext context) {
    if (_remaining.isNegative) {
      return const SizedBox.shrink();
    }
    final m = _remaining.inMinutes.toString().padLeft(2, '0');
    final s = (_remaining.inSeconds % 60).toString().padLeft(2, '0');
    return Semantics(
      label: 'Bypass active, $m minutes $s seconds remaining',
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: const Color(0xFFF5A623).withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
              color: const Color(0xFFF5A623).withValues(alpha: 0.25)),
        ),
        child: Row(
          children: [
            const Icon(Icons.timer_outlined,
                color: Color(0xFFF5A623), size: 16),
            const SizedBox(width: 8),
            Text(
              'Bypass active - $m:$s remaining',
              style: const TextStyle(
                color: Color(0xFFF5A623),
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ActionTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String subtitle;
  final VoidCallback onTap;

  const _ActionTile({
    required this.icon,
    required this.label,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: '$label. $subtitle',
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: const Color(0xFF141414),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(
            children: [
              Icon(icon,
                  color: Theme.of(context).colorScheme.primary, size: 22),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(subtitle,
                        style: const TextStyle(
                            color: Color(0xFF555555), fontSize: 13)),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded,
                  color: Color(0xFF333333), size: 22),
            ],
          ),
        ),
      ),
    );
  }
}
