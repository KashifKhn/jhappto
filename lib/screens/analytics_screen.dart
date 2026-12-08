import 'package:material_ui/material_ui.dart';

import '../services/currency_service.dart';
import '../services/stats_service.dart';
import '../services/target_apps_service.dart';
import 'share_card_screen.dart';

class AnalyticsScreen extends StatefulWidget {
  const AnalyticsScreen({super.key});

  @override
  State<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends State<AnalyticsScreen> {
  StatsSnapshot? _stats;
  List<DateTime> _history = [];
  DateTime? _cooldown;
  Money _money = CurrencyService.fallback;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final money = await CurrencyService.resolve();
    final results = await Future.wait<Object?>([
      StatsService.snapshot(),
      StatsService.getHistory(),
      TargetAppsService.getCooldownExpiry(),
    ]);
    if (!mounted) {
      return;
    }
    setState(() {
      _stats = results[0] as StatsSnapshot;
      _history = results[1] as List<DateTime>;
      _cooldown = results[2] as DateTime?;
      _money = money;
    });
  }

  String _motivation(StatsSnapshot stats) {
    if (stats.count == 0) {
      return 'No interceptions yet. Stay strong.';
    }
    if (stats.streak >= 7) {
      return 'A full week of self-control. Mom is impressed.';
    }
    if (stats.count < 5) {
      return 'Good start. Mom would be proud.';
    }
    if (stats.count < 15) {
      return "You're getting the hang of this.";
    }
    if (stats.count < 30) {
      return 'Seriously impressive self-control.';
    }
    return 'You are basically a chef now. 👨‍🍳';
  }

  Future<void> _confirmReset() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: const Color(0xFF1A1A1A),
        title: const Text('Reset all stats?',
            style: TextStyle(color: Colors.white)),
        content: const Text(
          'This clears your interception count, streak history, and cooldown. '
          'Your guarded apps are kept.',
          style: TextStyle(color: Color(0xFF888888)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel',
                style: TextStyle(color: Color(0xFF666666))),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child:
                const Text('Reset', style: TextStyle(color: Color(0xFFE84B2B))),
          ),
        ],
      ),
    );

    if (confirmed != true) {
      return;
    }

    await StatsService.reset();
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final stats = _stats;
    if (stats == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Guilt analytics'),
        backgroundColor: const Color(0xFF0E0E0E),
        surfaceTintColor: Colors.transparent,
        actions: [
          if (stats.count > 0)
            IconButton(
              tooltip: 'Share my stats',
              icon: const Icon(Icons.ios_share_rounded, size: 20),
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => ShareCardScreen(stats: stats, money: _money),
                ),
              ),
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          _BigStat(stats: stats, money: _money),
          const SizedBox(height: 16),
          _MotivationCard(message: _motivation(stats)),
          const SizedBox(height: 16),
          _RewardCard(stats: stats),
          const SizedBox(height: 16),
          if (_cooldown != null) ...[
            _ActiveCooldownCard(expiry: _cooldown!),
            const SizedBox(height: 16),
          ],
          _Heatmap(history: _history),
          const SizedBox(height: 16),
          _StatGrid(stats: stats, money: _money),
          const SizedBox(height: 24),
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
}

class _BigStat extends StatelessWidget {
  final StatsSnapshot stats;
  final Money money;

  const _BigStat({required this.stats, required this.money});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            const Color(0xFFE84B2B).withValues(alpha: 0.15),
            const Color(0xFF141414)
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(18),
        border:
            Border.all(color: const Color(0xFFE84B2B).withValues(alpha: 0.2)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          Expanded(
            child: _BigNum(value: '${stats.count}', label: 'slaps delivered'),
          ),
          Container(width: 1, height: 60, color: const Color(0xFF2A2A2A)),
          Expanded(
            child: _BigNum(
              value: money.format(stats.count * money.avgOrder),
              label: 'estimated saved',
            ),
          ),
        ],
      ),
    );
  }
}

class _BigNum extends StatelessWidget {
  final String value;
  final String label;

  const _BigNum({required this.value, required this.label});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: '$value $label',
      child: Column(
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 40,
                fontWeight: FontWeight.w800,
                color: Colors.white,
                letterSpacing: -1,
              ),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Color(0xFF666666), fontSize: 13),
          ),
        ],
      ),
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
          borderRadius: BorderRadius.circular(14)),
      child: Row(
        children: [
          const Text('💬', style: TextStyle(fontSize: 28)),
          const SizedBox(width: 14),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 15,
                fontWeight: FontWeight.w500,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RewardCard extends StatelessWidget {
  final StatsSnapshot stats;

  const _RewardCard({required this.stats});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFF141414),
        borderRadius: BorderRadius.circular(14),
        border:
            Border.all(color: const Color(0xFFF5A623).withValues(alpha: 0.2)),
      ),
      child: Row(
        children: [
          const Text('🏅', style: TextStyle(fontSize: 28)),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  stats.title,
                  style: const TextStyle(
                    color: Color(0xFFF5A623),
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  stats.nextTitle,
                  style:
                      const TextStyle(color: Color(0xFF888888), fontSize: 12.5),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ActiveCooldownCard extends StatefulWidget {
  final DateTime expiry;

  const _ActiveCooldownCard({required this.expiry});

  @override
  State<_ActiveCooldownCard> createState() => _ActiveCooldownCardState();
}

class _ActiveCooldownCardState extends State<_ActiveCooldownCard> {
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
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFF5A623).withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
        border:
            Border.all(color: const Color(0xFFF5A623).withValues(alpha: 0.25)),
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
                const Text(
                  'Bypass active',
                  style: TextStyle(
                    color: Color(0xFFF5A623),
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                  ),
                ),
                Text(
                  '$m:$s until mom comes back',
                  style:
                      const TextStyle(color: Color(0xFF888888), fontSize: 12),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Heatmap extends StatelessWidget {
  final List<DateTime> history;

  const _Heatmap({required this.history});

  @override
  Widget build(BuildContext context) {
    final today = DateTime.now();
    final start = DateTime(today.year, today.month, today.day)
        .subtract(const Duration(days: 27));
    final counts = List<int>.filled(28, 0);
    for (final entry in history) {
      final day = DateTime(entry.year, entry.month, entry.day);
      final index = day.difference(start).inDays;
      if (index >= 0 && index < 28) {
        counts[index]++;
      }
    }

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
          color: const Color(0xFF141414),
          borderRadius: BorderRadius.circular(14)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Last 28 days',
            style: TextStyle(
                color: Colors.white, fontSize: 14, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 12),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: 28,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 7,
              mainAxisSpacing: 6,
              crossAxisSpacing: 6,
            ),
            itemBuilder: (context, index) {
              final date = start.add(Duration(days: index));
              final count = counts[index];
              final color = count == 0
                  ? const Color(0xFF1E1E1E)
                  : const Color(0xFFE84B2B).withValues(
                      alpha:
                          (0.25 + (count.clamp(1, 4) * 0.18)).clamp(0.25, 1.0),
                    );
              return Semantics(
                label:
                    '${date.month}/${date.day}: $count interception${count == 1 ? '' : 's'}',
                child: Container(
                  decoration: BoxDecoration(
                    color: color,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 10),
          const Text(
            'Each square is one day. Brighter means more interceptions.',
            style: TextStyle(color: Color(0xFF555555), fontSize: 12),
          ),
        ],
      ),
    );
  }
}

class _StatGrid extends StatelessWidget {
  final StatsSnapshot stats;
  final Money money;

  const _StatGrid({required this.stats, required this.money});

  @override
  Widget build(BuildContext context) {
    final last = stats.daysSinceLast < 0
        ? 'No slips yet'
        : stats.daysSinceLast == 0
            ? 'Today'
            : '${stats.daysSinceLast} day${stats.daysSinceLast == 1 ? '' : 's'} ago';

    return Column(
      children: [
        Row(
          children: [
            _GridCell(label: 'Today', value: '${stats.todayCount}'),
            const SizedBox(width: 10),
            _GridCell(label: 'This week', value: '${stats.weekCount}'),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            _GridCell(
                label: 'Daily average',
                value: stats.dailyAverage.toStringAsFixed(1)),
            const SizedBox(width: 10),
            _GridCell(
              label: 'Best streak',
              value: '${stats.bestStreak} '
                  'day${stats.bestStreak == 1 ? '' : 's'}',
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            _GridCell(label: 'Last interception', value: last),
            const SizedBox(width: 10),
            _GridCell(
                label: 'Avg order cost',
                value: money.formatPrecise(money.avgOrder)),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            _GridCell(
              label: 'Saved this week',
              value: money.format(stats.weekCount * money.avgOrder),
            ),
            const SizedBox(width: 10),
            _GridCell(
                label: 'Days protected', value: '${stats.daysSinceInstall}'),
          ],
        ),
      ],
    );
  }
}

class _GridCell extends StatelessWidget {
  final String label;
  final String value;

  const _GridCell({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Semantics(
        label: '$label: $value',
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
              color: const Color(0xFF141414),
              borderRadius: BorderRadius.circular(12)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label,
                  style:
                      const TextStyle(color: Color(0xFF555555), fontSize: 12)),
              const SizedBox(height: 6),
              Text(
                value,
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w600),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
