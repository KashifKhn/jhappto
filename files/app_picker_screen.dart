import 'package:flutter/material.dart';
import 'package:device_apps/device_apps.dart';
import '../services/target_apps_service.dart';

class AppPickerScreen extends StatefulWidget {
  const AppPickerScreen({super.key});
  @override
  State<AppPickerScreen> createState() => _AppPickerScreenState();
}

class _AppPickerScreenState extends State<AppPickerScreen> {
  List<ApplicationWithIcon> _apps = [];
  Set<String> _selected = {};
  bool _loading = true;
  String _query = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final results = await Future.wait([
      DeviceApps.getInstalledApplications(
        includeSystemApps: false,
        includeAppIcons: true,
        onlyAppsWithLaunchIntent: true,
      ),
      TargetAppsService.getTargetPackages(),
    ]);

    final apps = (results[0] as List)
        .whereType<ApplicationWithIcon>()
        .toList()
      ..sort((a, b) => a.appName.toLowerCase().compareTo(b.appName.toLowerCase()));

    if (mounted) {
      setState(() {
        _apps     = apps;
        _selected = results[1] as Set<String>;
        _loading  = false;
      });
    }
  }

  Future<void> _toggle(String pkg, bool on) async {
    setState(() => on ? _selected.add(pkg) : _selected.remove(pkg));
    await TargetAppsService.saveTargetPackages(_selected);
  }

  List<ApplicationWithIcon> get _filtered {
    if (_query.isEmpty) return _apps;
    final q = _query.toLowerCase();
    return _apps.where((a) =>
        a.appName.toLowerCase().contains(q) ||
        a.packageName.toLowerCase().contains(q)).toList();
  }

  // Well-known food delivery package names for quick-find chips
  static const _foodKeywords = [
    'food', 'panda', 'uber', 'eat', 'swiggy', 'zomato', 'careem',
    'talabat', 'noon', 'blinkit', 'delivery',
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Guarded apps'),
        backgroundColor: const Color(0xFF0E0E0E),
        surfaceTintColor: Colors.transparent,
        actions: [
          if (_selected.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(right: 16),
              child: Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.primary.withOpacity(.12),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text('${_selected.length} on',
                      style: TextStyle(color: theme.colorScheme.primary,
                          fontSize: 13, fontWeight: FontWeight.w600)),
                ),
              ),
            ),
        ],
      ),
      body: Column(
        children: [
          // Search
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: TextField(
              onChanged: (v) => setState(() => _query = v),
              style: const TextStyle(color: Colors.white, fontSize: 15),
              decoration: InputDecoration(
                hintText: 'Search apps…',
                hintStyle: const TextStyle(color: Color(0xFF444444)),
                prefixIcon: const Icon(Icons.search, color: Color(0xFF444444), size: 20),
                filled: true,
                fillColor: const Color(0xFF1A1A1A),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
                contentPadding: const EdgeInsets.symmetric(vertical: 0),
              ),
            ),
          ),

          // Quick-find chips
          if (_query.isEmpty)
            SizedBox(
              height: 44,
              child: ListView.separated(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                scrollDirection: Axis.horizontal,
                itemCount: _foodKeywords.length,
                separatorBuilder: (_, __) => const SizedBox(width: 6),
                itemBuilder: (_, i) => ActionChip(
                  label: Text(_foodKeywords[i]),
                  labelStyle: const TextStyle(fontSize: 12, color: Color(0xFF888888)),
                  backgroundColor: const Color(0xFF1A1A1A),
                  side: const BorderSide(color: Color(0xFF2A2A2A)),
                  padding: const EdgeInsets.symmetric(horizontal: 2),
                  visualDensity: VisualDensity.compact,
                  onPressed: () => setState(() => _query = _foodKeywords[i]),
                ),
              ),
            ),

          const SizedBox(height: 4),

          // App list
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _filtered.isEmpty
                    ? Center(
                        child: Text('No apps match "$_query"',
                            style: theme.textTheme.bodyMedium))
                    : ListView.builder(
                        itemCount: _filtered.length,
                        itemBuilder: (_, i) {
                          final app = _filtered[i];
                          final on  = _selected.contains(app.packageName);
                          return _AppTile(app: app, on: on,
                              onToggle: (v) => _toggle(app.packageName, v));
                        },
                      ),
          ),
        ],
      ),
    );
  }
}

class _AppTile extends StatelessWidget {
  final ApplicationWithIcon app;
  final bool on;
  final ValueChanged<bool> onToggle;

  const _AppTile({required this.app, required this.on, required this.onToggle});

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      color: on
          ? Theme.of(context).colorScheme.primary.withOpacity(0.05)
          : Colors.transparent,
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        leading: ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: Image.memory(app.icon, width: 44, height: 44, fit: BoxFit.cover),
        ),
        title: Text(app.appName,
            style: TextStyle(
                color: Colors.white,
                fontSize: 15,
                fontWeight: on ? FontWeight.w600 : FontWeight.w400)),
        subtitle: Text(app.packageName,
            style: const TextStyle(color: Color(0xFF444444), fontSize: 11),
            maxLines: 1, overflow: TextOverflow.ellipsis),
        trailing: Switch(value: on, onChanged: onToggle),
      ),
    );
  }
}
