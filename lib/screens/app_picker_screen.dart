import 'package:flutter/material.dart';

import '../services/permission_service.dart';
import '../services/target_apps_service.dart';

class AppPickerScreen extends StatefulWidget {
  const AppPickerScreen({super.key});

  @override
  State<AppPickerScreen> createState() => _AppPickerScreenState();
}

class _AppPickerScreenState extends State<AppPickerScreen> {
  List<FoodApp> _apps = [];
  Set<String> _selected = {};
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final results = await Future.wait([
      PermissionService.getKnownFoodApps(),
      TargetAppsService.getTargetPackages(),
    ]);

    final apps = results[0] as List<FoodApp>
      ..sort((a, b) => a.appName.toLowerCase().compareTo(b.appName.toLowerCase()));

    if (!mounted) {
      return;
    }
    setState(() {
      _apps = apps;
      _selected = results[1] as Set<String>;
      _loading = false;
    });
  }

  Future<void> _toggle(String pkg, bool on) async {
    setState(() => on ? _selected.add(pkg) : _selected.remove(pkg));
    await TargetAppsService.saveTargetPackages(_selected);
  }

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
                    color: theme.colorScheme.primary.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    '${_selected.length} on',
                    style: TextStyle(color: theme.colorScheme.primary, fontSize: 13, fontWeight: FontWeight.w600),
                  ),
                ),
              ),
            ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _apps.isEmpty
              ? Padding(
                  padding: const EdgeInsets.all(32),
                  child: Center(
                    child: Text(
                      'No known food delivery apps found on this device.',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyLarge,
                    ),
                  ),
                )
              : ListView.builder(
                  itemCount: _apps.length,
                  itemBuilder: (_, i) {
                    final app = _apps[i];
                    final on = _selected.contains(app.packageName);
                    return _AppTile(app: app, on: on, onToggle: (v) => _toggle(app.packageName, v));
                  },
                ),
    );
  }
}

class _AppTile extends StatelessWidget {
  final FoodApp app;
  final bool on;
  final ValueChanged<bool> onToggle;

  const _AppTile({required this.app, required this.on, required this.onToggle});

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      color: on ? Theme.of(context).colorScheme.primary.withValues(alpha: 0.05) : Colors.transparent,
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        title: Text(
          app.appName,
          style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: on ? FontWeight.w600 : FontWeight.w400),
        ),
        subtitle: Text(
          app.packageName,
          style: const TextStyle(color: Color(0xFF444444), fontSize: 11),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        trailing: Switch(value: on, onChanged: onToggle),
      ),
    );
  }
}
