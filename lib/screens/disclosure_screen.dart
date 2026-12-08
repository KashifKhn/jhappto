import 'package:material_ui/material_ui.dart';

import '../services/app_config.dart';
import '../services/disclosure_service.dart';
import '../services/permission_service.dart';

/// Standalone prominent disclosure required for AccessibilityService use on
/// Google Play. It is shown before onboarding and must not be bundled with
/// other consent.
class DisclosureScreen extends StatefulWidget {
  final VoidCallback onAccepted;

  const DisclosureScreen({super.key, required this.onAccepted});

  @override
  State<DisclosureScreen> createState() => _DisclosureScreenState();
}

class _DisclosureScreenState extends State<DisclosureScreen> {
  bool _consented = false;
  bool _busy = false;

  Future<void> _accept() async {
    if (!_consented || _busy) {
      return;
    }
    setState(() => _busy = true);
    await DisclosureService.accept();
    if (mounted) {
      widget.onAccepted();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(24, 24, 24, 12),
                children: [
                  Semantics(
                    header: true,
                    child: Text(
                      'Before you\nstart',
                      style:
                          theme.textTheme.displayLarge?.copyWith(height: 1.05),
                    ),
                  ),
                  const SizedBox(height: 18),
                  Text(
                    'jhappto is an opt-in self-control tool. It uses Android '
                    'Accessibility to notice when you open one of the delivery '
                    'apps you chose, then shows a full-screen reminder.',
                    style: theme.textTheme.bodyLarge,
                  ),
                  const SizedBox(height: 18),
                  const _DisclosurePoint(
                    icon: Icons.visibility_off_outlined,
                    title: 'Only app names, never content',
                    body:
                        'Window-content retrieval is disabled. jhappto cannot '
                        'read your screen, messages, keystrokes, or passwords.',
                  ),
                  const _DisclosurePoint(
                    icon: Icons.layers_outlined,
                    title: 'Display over other apps',
                    body:
                        'Android needs this permission to show the warning on '
                        'top of the app you opened. It cannot draw over settings '
                        'or password screens.',
                  ),
                  const _DisclosurePoint(
                    icon: Icons.cloud_off_outlined,
                    title: 'Nothing leaves your phone',
                    body:
                        'There is no account, no server, no analytics, and no '
                        'internet permission. Your choices and counts stay in '
                        'local storage.',
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 4, 24, 20),
              child: Column(
                children: [
                  TextButton(
                    onPressed: () =>
                        PermissionService.openUrl(AppConfig.privacyPolicyUrl),
                    style: TextButton.styleFrom(padding: EdgeInsets.zero),
                    child: const Text('Read the full privacy policy'),
                  ),
                  Semantics(
                    label: 'Consent to Accessibility use',
                    child: CheckboxListTile(
                      value: _consented,
                      onChanged: (value) =>
                          setState(() => _consented = value ?? false),
                      controlAffinity: ListTileControlAffinity.leading,
                      contentPadding: EdgeInsets.zero,
                      activeColor: theme.colorScheme.primary,
                      title: const Text(
                        'I understand and consent to jhappto using Accessibility '
                        'to identify foreground apps and show warnings.',
                        style: TextStyle(
                            color: Colors.white, fontSize: 14, height: 1.4),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  ElevatedButton(
                    onPressed: _consented && !_busy ? _accept : null,
                    child: _busy
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                                strokeWidth: 2, color: Colors.white),
                          )
                        : const Text('Agree and continue'),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'You can turn protection off at any time in Android Settings.',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DisclosurePoint extends StatelessWidget {
  final IconData icon;
  final String title;
  final String body;

  const _DisclosurePoint(
      {required this.icon, required this.title, required this.body});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF141414),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFF222222)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: const Color(0xFFE84B2B), size: 22),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 14,
                      fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 4),
                Text(
                  body,
                  style: const TextStyle(
                      color: Color(0xFF888888), fontSize: 13, height: 1.4),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
