import 'package:material_ui/material_ui.dart';

import '../services/app_config.dart';
import '../services/permission_service.dart';

class PrivacyScreen extends StatefulWidget {
  const PrivacyScreen({super.key});

  @override
  State<PrivacyScreen> createState() => _PrivacyScreenState();
}

class _PrivacyScreenState extends State<PrivacyScreen> {
  String _version = AppConfig.version;

  @override
  void initState() {
    super.initState();
    _loadVersion();
  }

  Future<void> _loadVersion() async {
    final version = await PermissionService.getAppVersion();
    if (!mounted || version == null) {
      return;
    }
    setState(() => _version = version);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Privacy & about'),
        backgroundColor: const Color(0xFF0E0E0E),
        surfaceTintColor: Colors.transparent,
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 36),
        children: [
          const _Section(
            title: 'What jhappto collects',
            body: 'Nothing. There is no account, no server, no analytics SDK, '
                'and no internet permission. Interception counts, guarded apps, '
                'settings, and streaks are stored only on this device in '
                'private app storage.',
          ),
          const _Section(
            title: 'Accessibility',
            body: 'Android exposes the foreground package name through the '
                'Accessibility API. jhappto reads that package name only. Its '
                'service config sets canRetrieveWindowContent="false", so it '
                'cannot inspect screen content, text fields, or notifications.',
          ),
          const _Section(
            title: 'Display over other apps',
            body: 'Used for one purpose: drawing the warning screen over the '
                'delivery app you opened. It is never used for ads or floating '
                'widgets.',
          ),
          const _Section(
            title: 'Notifications',
            body: 'Optional. If you enable the daily nudge, the reminder is '
                'scheduled locally with Android AlarmManager. No push service '
                'or network connection is involved.',
          ),
          const _Section(
            title: 'Removing your data',
            body: 'Reset stats inside Guilt analytics, or uninstall the app. '
                'Uninstalling removes all locally stored data.',
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: () =>
                PermissionService.openUrl(AppConfig.privacyPolicyUrl),
            icon: const Icon(Icons.open_in_new_rounded, size: 18),
            label: const Text('Open privacy policy'),
            style: OutlinedButton.styleFrom(
                minimumSize: const Size(double.infinity, 48)),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: () => PermissionService.openUrl(AppConfig.sourceUrl),
            icon: const Icon(Icons.code_rounded, size: 18),
            label: const Text('View source'),
            style: OutlinedButton.styleFrom(
                minimumSize: const Size(double.infinity, 48)),
          ),
          const SizedBox(height: 24),
          Center(
            child: Text(
              'jhappto $_version · Android only',
              style: theme.textTheme.bodyMedium,
            ),
          ),
        ],
      ),
    );
  }
}

class _Section extends StatelessWidget {
  final String title;
  final String body;

  const _Section({required this.title, required this.body});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            header: true,
            child: Text(
              title,
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w600),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            body,
            style: const TextStyle(
                color: Color(0xFF888888), fontSize: 14, height: 1.55),
          ),
        ],
      ),
    );
  }
}
