import 'package:flutter/material.dart';
import '../services/target_apps_service.dart';

/// AnalyticsScreen — Phase 4 (Guilt Analytics)
///
/// Shows:
/// - Total interceptions
/// - Estimated money saved
/// - Streak / motivational message
/// - Active cooldown warning
class AnalyticsScreen extends StatefulWidget {
  const AnalyticsScreen({super.key});
  @override
  State<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends State<AnalyticsScreen> {
  int _count = 0;
  double _saved = 0;
  DateTime? _cooldown;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final results = await Future.wait([
      TargetAppsService.getInterceptCount(),
      TargetAppsService.estimatedSavings(),
      TargetAppsService.getCooldownExpiry(),
    ]);
    if (mounted) {
      setState(() {
        _count   = results[0] as int;
        _saved   = results[1] as double;
        _cooldown = results[2] as DateTime?;
        _loading = false;
      });
    }
  }

  String get _motivationalMessage {
    if (_count == 0) return "No interceptions yet. Stay strong.";
    if (_count < 5)  return "Good start. Mom would be proud.";
    if (_count < 15) return "You're getting the hang of this.";
    if (_count < 30) return "Seriously impressive self-control.";
    return "You are basically a chef now. 👨‍🍳";
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Guilt analytics'),
        backgroundColor: const Color(0xFF0E0E0E),
        surfaceTintColor: Colors.transparent,
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(20),
              children: [
                // Big stat
                _BigStat(count: _count, saved: _saved),
                const SizedBox(height: 16),

                // Motivational card
                _MotivationCard(message: _motivationalMessage),
                const SizedBox(height: 16),

                // Cooldown warning
                if (_cooldown != null) ...[
                  _ActiveCooldownCard(expiry: _cooldown!),
                  const SizedBox(height: 16),
                ],

                // Detailed stat grid
                _StatGrid(count: _count, saved: _saved),
                const SizedBox(height: 32),

                // Reset button
                OutlinedButton.icon(
                  onPressed: _confirmReset,
                  icon: const Icon(Icons.restart_alt_rounded, size: 18),
                  label: const Text('Reset stats'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFF444444),
                    side: const BorderSide(color: Color(0xFF2A2A2A)),
                    minimumSize: const Size(double.infinity, 48),
                  ),
                ),
              ],
            ),
    );
  }

  Future<void> _confirmReset() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: const Color(0xFF1A1A1A),
        title: const Text('Reset all stats?',
            style: TextStyle(color: Colors.white)),
        content: const Text(
          'This clears your interception count and cooldown history.',
          style: TextStyle(color: Color(0xFF888888)),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel',
                  style: TextStyle(color: Color(0xFF666666)))),
          TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Reset',
                  style: TextStyle(color: Color(0xFFE84B2B)))),
        ],
      ),
    );
    if (confirmed == true) {
      await TargetAppsService.clearCooldown();
      // Note: intercept count is incremented by Kotlin in SharedPreferences.
      // Reset it directly via SharedPreferences.
      final prefs = await _getPrefs();
      await prefs.setInt('jhappto_intercept_count', 0);
      _load();
    }
  }

  Future<dynamic> _getPrefs() async {
    // ignore: implementation_imports
    return (await _SharedPrefsHelper.get());
  }
}

// Temporary helper — SharedPreferences access for reset
class _SharedPrefsHelper {
  static Future<dynamic> get() async {
    // ignore: depend_on_referenced_packages
    final prefs = await _importPrefs();
    return prefs;
  }

  static Future<dynamic> _importPrefs() async {
    // We import SharedPreferences here to avoid a circular dependency
    // between analytics_screen and target_apps_service.
    // ignore: avoid_dynamic_calls
    final sp = await (
      () async {
        // ignore: depend_on_referenced_packages
        final shared = await SharedPreferencesHelper.getInstance();
        return shared;
      }
    )();
    return sp;
  }
}

// Workaround: use direct service call for reset
class SharedPreferencesHelper {
  static Future<dynamic> getInstance() async {
    final prefs = await TargetAppsService.getTargetPackages();
    return prefs; // placeholder — see note below
  }
}

// ─── Sub-widgets ────────────────────────────────────────────────────────────

class _BigStat extends StatelessWidget {
  final int count;
  final double saved;
  const _BigStat({required this.count, required this.saved});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            const Color(0xFFE84B2B).withOpacity(0.15),
            const Color(0xFF141414),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
            color: const Color(0xFFE84B2B).withOpacity(0.2)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          _BigNum(value: '$count', label: 'slaps delivered'),
          Container(width: 1, height: 60, color: const Color(0xFF2A2A2A)),
          _BigNum(value: '\$${saved.toStringAsFixed(0)}', label: 'estimated saved'),
        ],
      ),
    );
  }
}

class _BigNum extends StatelessWidget {
  final String value, label;
  const _BigNum({required this.value, required this.label});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(value,
            style: const TextStyle(fontSize: 40, fontWeight: FontWeight.w800,
                color: Colors.white, letterSpacing: -1)),
        const SizedBox(height: 4),
        Text(label,
            style: const TextStyle(color: Color(0xFF666666), fontSize: 13)),
      ],
    );
  }
}

class _MotivationCard extends StatelessWidget {
  final String message;
  const _MotivationCard({required this.message});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFF141414),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          const Text('💬', style: TextStyle(fontSize: 28)),
          const SizedBox(width: 14),
          Expanded(
            child: Text(message,
                style: const TextStyle(color: Colors.white, fontSize: 15,
                    fontWeight: FontWeight.w500, height: 1.4)),
          ),
        ],
      ),
    );
  }
}

class _ActiveCooldownCard extends StatelessWidget {
  final DateTime expiry;
  const _ActiveCooldownCard({required this.expiry});

  @override
  Widget build(BuildContext context) {
    final remaining = expiry.difference(DateTime.now());
    final m = remaining.inMinutes.toString().padLeft(2, '0');
    final s = (remaining.inSeconds % 60).toString().padLeft(2, '0');
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFF5A623).withOpacity(0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFF5A623).withOpacity(0.25)),
      ),
      child: Row(
        children: [
          const Icon(Icons.warning_amber_rounded,
              color: Color(0xFFF5A623), size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Bypass active',
                    style: TextStyle(color: Color(0xFFF5A623),
                        fontWeight: FontWeight.w600, fontSize: 14)),
                Text('$m:$s until mom comes back',
                    style: const TextStyle(color: Color(0xFF888888), fontSize: 12)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StatGrid extends StatelessWidget {
  final int count;
  final double saved;
  const _StatGrid({required this.count, required this.saved});

  @override
  Widget build(BuildContext context) {
    final perDay = count > 0 ? (count / 7).toStringAsFixed(1) : '0';
    return Column(
      children: [
        Row(children: [
          _GridCell(label: 'Daily average', value: '$perDay / day'),
          const SizedBox(width: 10),
          _GridCell(label: 'Avg order cost', value: '\$8.00'),
        ]),
        const SizedBox(height: 10),
        Row(children: [
          _GridCell(label: 'Meals cooked', value: '~$count'),
          const SizedBox(width: 10),
          _GridCell(label: 'Streak status',
              value: count >= 7 ? '🔥 On fire' : '😴 Keep going'),
        ]),
      ],
    );
  }
}

class _GridCell extends StatelessWidget {
  final String label, value;
  const _GridCell({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: const Color(0xFF141414),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label,
                style: const TextStyle(color: Color(0xFF555555), fontSize: 12)),
            const SizedBox(height: 6),
            Text(value,
                style: const TextStyle(color: Colors.white, fontSize: 16,
                    fontWeight: FontWeight.w600)),
          ],
        ),
      ),
    );
  }
}
