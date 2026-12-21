import 'package:material_ui/material_ui.dart';

import '../services/permission_service.dart';
import '../services/target_apps_service.dart';

class AppPickerScreen extends StatefulWidget {
  const AppPickerScreen({super.key});

  @override
  State<AppPickerScreen> createState() => _AppPickerScreenState();
}

class _AppPickerScreenState extends State<AppPickerScreen> {
  static final _packagePattern =
      RegExp(r'^[a-zA-Z][a-zA-Z0-9_]*(\.[a-zA-Z0-9_]+)+$');

  List<FoodApp> _apps = [];
  Set<String> _selected = {};
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final results = await Future.wait<Object?>([
      PermissionService.getKnownFoodApps(),
      TargetAppsService.getTargetPackages(),
      TargetAppsService.getCustomAppNames(),
    ]);

    final known = results[0] as List<FoodApp>;
    final selected = results[1] as Set<String>;
    final customNames = results[2] as Map<String, String>;
    final knownPackages = known.map((a) => a.packageName).toSet();

    // Anything guarded manually (or no longer installed but still selected)
    // still has to be visible and switchable.
    final manual = selected.where((pkg) => !knownPackages.contains(pkg)).map(
          (pkg) => FoodApp(
            packageName: pkg,
            appName: customNames[pkg]?.trim().isNotEmpty == true
                ? customNames[pkg]!.trim()
                : pkg,
            isManual: true,
          ),
        );

    final apps = [...known, ...manual]..sort(
        (a, b) => a.appName.toLowerCase().compareTo(b.appName.toLowerCase()));

    if (!mounted) {
      return;
    }
    setState(() {
      _apps = apps;
      _selected = selected;
      _loading = false;
    });
  }

  Future<void> _toggle(String pkg, bool on) async {
    setState(() => on ? _selected.add(pkg) : _selected.remove(pkg));
    await TargetAppsService.saveTargetPackages(_selected);
  }

  Future<void> _addManualPackage() async {
    final entry = await showDialog<({String package, String name})>(
      context: context,
      builder: (_) => const _AddPackageDialog(),
    );
    if (entry == null || entry.package.isEmpty) {
      return;
    }
    if (!_packagePattern.hasMatch(entry.package)) {
      _snack(
          'That does not look like an Android package name (e.g. com.example.app).');
      return;
    }

    final alreadyGuarded = _selected.contains(entry.package);
    if (entry.name.isNotEmpty) {
      await TargetAppsService.saveCustomAppName(entry.package, entry.name);
    }
    if (!alreadyGuarded) {
      await TargetAppsService.addTarget(entry.package);
    }
    await _load();
    _snack(
      alreadyGuarded
          ? (entry.name.isEmpty
              ? '${entry.package} is already guarded.'
              : 'Updated the label for ${entry.package}.')
          : 'Added ${entry.package}. Guarding is now on for it.',
    );
  }

  void _snack(String message) {
    if (!mounted) {
      return;
    }
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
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
              padding: const EdgeInsets.only(right: 4),
              child: Center(
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.primary.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    '${_selected.length} on',
                    style: TextStyle(
                      color: theme.colorScheme.primary,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ),
          IconButton(
            tooltip: 'Add a package manually',
            icon: const Icon(Icons.add_circle_outline_rounded),
            onPressed: _addManualPackage,
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _apps.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(32),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'No known food delivery apps found on this device.',
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodyLarge,
                        ),
                        const SizedBox(height: 16),
                        ElevatedButton.icon(
                          onPressed: _addManualPackage,
                          icon: const Icon(Icons.add_rounded, size: 18),
                          label: const Text('Add a package manually'),
                        ),
                      ],
                    ),
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.only(bottom: 24),
                  itemCount: _apps.length,
                  itemBuilder: (_, i) {
                    final app = _apps[i];
                    final on = _selected.contains(app.packageName);
                    return _AppTile(
                      app: app,
                      on: on,
                      onToggle: (v) => _toggle(app.packageName, v),
                    );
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
      color: on
          ? Theme.of(context).colorScheme.primary.withValues(alpha: 0.05)
          : Colors.transparent,
      child: Semantics(
        label: '${app.appName}, ${on ? 'guarded' : 'not guarded'}',
        child: ListTile(
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          title: Text(
            app.appName,
            style: TextStyle(
              color: Colors.white,
              fontSize: 15,
              fontWeight: on ? FontWeight.w600 : FontWeight.w400,
            ),
          ),
          subtitle: Text(
            app.isManual
                ? '${app.packageName} · manually added'
                : app.packageName,
            style: const TextStyle(color: Color(0xFF444444), fontSize: 11),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          trailing: Switch(value: on, onChanged: onToggle),
        ),
      ),
    );
  }
}

class _AddPackageDialog extends StatefulWidget {
  const _AddPackageDialog();

  @override
  State<_AddPackageDialog> createState() => _AddPackageDialogState();
}

class _AddPackageDialogState extends State<_AddPackageDialog> {
  final _packageController = TextEditingController();
  final _nameController = TextEditingController();

  @override
  void dispose() {
    _packageController.dispose();
    _nameController.dispose();
    super.dispose();
  }

  void _submit() {
    Navigator.pop(
      context,
      (
        package: _packageController.text.trim(),
        name: _nameController.text.trim(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: const Color(0xFF1A1A1A),
      title: const Text(
        'Add a package',
        style: TextStyle(color: Colors.white),
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Not in the list? Enter the Android package name from the app’s '
            'Play Store page (id=...).',
            style:
                TextStyle(color: Color(0xFF888888), fontSize: 13, height: 1.4),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _packageController,
            autofocus: true,
            style: const TextStyle(color: Colors.white),
            decoration: const InputDecoration(
              labelText: 'Package name',
              hintText: 'com.example.delivery',
              border: OutlineInputBorder(),
            ),
            onSubmitted: (_) => _submit(),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _nameController,
            style: const TextStyle(color: Colors.white),
            decoration: const InputDecoration(
              labelText: 'Display name (optional)',
              hintText: 'That burger app',
              border: OutlineInputBorder(),
            ),
            onSubmitted: (_) => _submit(),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text(
            'Cancel',
            style: TextStyle(color: Color(0xFF666666)),
          ),
        ),
        TextButton(
          onPressed: _submit,
          child: const Text(
            'Add',
            style: TextStyle(color: Color(0xFFE84B2B)),
          ),
        ),
      ],
    );
  }
}
