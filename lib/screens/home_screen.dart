import 'package:flutter/material.dart';

import '../services/currency_service.dart';
import '../services/permission_service.dart';
import '../services/target_apps_service.dart';
import 'analytics_screen.dart';
import 'app_picker_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with WidgetsBindingObserver {
  bool _serviceEnabled = false;
  bool _overlayAllowed = false;
  int _targetCount = 0;
  int _interceptCount = 0;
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
    final results = await Future.wait([
      PermissionService.isAccessibilityServiceEnabled(),
      PermissionService.canDrawOverlays(),
      TargetAppsService.getTargetPackages(),
      TargetAppsService.getInterceptCount(),
      TargetAppsService.getCooldownExpiry(),
    ]);
    if (!mounted) {
      return;
    }
    setState(() {
      _serviceEnabled = results[0] as bool;
      _overlayAllowed = results[1] as bool;
      _targetCount = (results[2] as Set).length;
      _interceptCount = results[3] as int;
      _cooldownExpiry = results[4] as DateTime?;
      _money = money;
    });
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
                    icon: const Icon(Icons.refresh_rounded, size: 20),
                    color: const Color(0xFF444444),
                    onPressed: _refresh,
                  ),
                ],
              ),
              const SizedBox(height: 24),
              _StatusCard(
                serviceEnabled: _serviceEnabled,
                overlayAllowed: _overlayAllowed,
                onFixService: () async {
                  await PermissionService.openAccessibilitySettings();
                },
                onFixOverlay: () async {
                  await PermissionService.openOverlaySettings();
                },
              ),
              const SizedBox(height: 12),
              if (_cooldownExpiry != null) ...[
                _CooldownBanner(expiry: _cooldownExpiry!),
                const SizedBox(height: 12),
              ],
              _StatsRow(interceptCount: _interceptCount, money: _money),
              const SizedBox(height: 20),
              _ActionTile(
                icon: Icons.shield_outlined,
                label: 'Guarded apps',
                subtitle: '$_targetCount app${_targetCount == 1 ? '' : 's'} selected',
                onTap: () async {
                  await Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const AppPickerScreen()),
                  );
                  _refresh();
                },
              ),
              const SizedBox(height: 10),
              _ActionTile(
                icon: Icons.bar_chart_rounded,
                label: 'Guilt analytics',
                subtitle: '$_interceptCount interceptions logged',
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const AnalyticsScreen()),
                ),
              ),
              const SizedBox(height: 32),
              Center(
                child: Text('Mom is watching. 👁', style: theme.textTheme.bodyMedium),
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
  final VoidCallback onFixService;
  final VoidCallback onFixOverlay;

  const _StatusCard({
    required this.serviceEnabled,
    required this.overlayAllowed,
    required this.onFixService,
    required this.onFixOverlay,
  });

  @override
  Widget build(BuildContext context) {
    final allGood = serviceEnabled && overlayAllowed;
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
            style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w500),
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

class _StatsRow extends StatelessWidget {
  final int interceptCount;
  final Money money;

  const _StatsRow({required this.interceptCount, required this.money});

  @override
  Widget build(BuildContext context) {
    final saved = money.format(interceptCount * money.avgOrder);
    return Row(
      children: [
        _StatChip(value: '$interceptCount', label: 'slaps'),
        const SizedBox(width: 10),
        _StatChip(value: saved, label: 'saved'),
        const SizedBox(width: 10),
        _StatChip(
          value: interceptCount > 0 ? '💪' : '🆕',
          label: interceptCount > 0 ? 'strong' : 'new',
        ),
      ],
    );
  }
}

class _StatChip extends StatelessWidget {
  final String value;
  final String label;

  const _StatChip({required this.value, required this.label});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: const Color(0xFF141414),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            Text(
              value,
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: Colors.white),
            ),
            const SizedBox(height: 2),
            Text(label, style: const TextStyle(fontSize: 12, color: Color(0xFF555555))),
          ],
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
    _tick();
  }

  void _tick() {
    if (!mounted) {
      return;
    }
    setState(() => _remaining = widget.expiry.difference(DateTime.now()));
    if (_remaining.isNegative) {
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
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFFF5A623).withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFF5A623).withValues(alpha: 0.25)),
      ),
      child: Row(
        children: [
          const Icon(Icons.timer_outlined, color: Color(0xFFF5A623), size: 16),
          const SizedBox(width: 8),
          Text(
            'Bypass active - $m:$s remaining',
            style: const TextStyle(color: Color(0xFFF5A623), fontSize: 13, fontWeight: FontWeight.w500),
          ),
        ],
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
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: const Color(0xFF141414),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          children: [
            Icon(icon, color: Theme.of(context).colorScheme.primary, size: 22),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w500),
                  ),
                  const SizedBox(height: 2),
                  Text(subtitle, style: const TextStyle(color: Color(0xFF555555), fontSize: 13)),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded, color: Color(0xFF333333), size: 22),
          ],
        ),
      ),
    );
  }
}
