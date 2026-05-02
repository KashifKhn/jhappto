import 'package:flutter/material.dart';

import '../services/permission_service.dart';
import 'home_screen.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  int _step = 0;
  bool _busy = false;

  static const _steps = [
    _Step(
      emoji: '👋',
      title: 'Meet\njhappto',
      body:
          'jhappto watches for food delivery apps opening on your phone. The moment you try to open one - mom intervenes.\n\nIt needs one permission to do its job.',
      cta: "Let's go",
    ),
    _Step(
      emoji: '♿',
      title: 'Enable\nAccessibility',
      body:
          'jhappto needs Accessibility access to detect which app is in the foreground.\n\nIt only reads app package names - never your screen, messages, or any content.',
      cta: 'Open Accessibility Settings',
      isOpenSettings: true,
    ),
    _Step(
      emoji: '🔍',
      title: 'Toggle\nit on',
      body:
          'In Accessibility Settings:\n\n1. Tap "Downloaded" or "Installed apps"\n2. Find "jhappto Food Guard"\n3. Toggle it ON\n4. Confirm the system dialog\n\nThen come back here.',
      cta: 'Check - I enabled it',
      isCheck: true,
    ),
    _Step(
      emoji: '🔋',
      title: 'Last step:\nBattery',
      body:
          'On some phones (Samsung, Xiaomi, Oppo) the system kills background services to save battery.\n\nExempt jhappto so it stays alive 24/7.',
      cta: 'Exempt from battery saver',
      isOpenBattery: true,
      canSkip: true,
    ),
  ];

  Future<void> _handleCta() async {
    final step = _steps[_step];

    if (step.isOpenSettings) {
      await PermissionService.openAccessibilitySettings();
      setState(() => _step++);
      return;
    }

    if (step.isCheck) {
      setState(() => _busy = true);
      final ok = await PermissionService.isAccessibilityServiceEnabled();
      setState(() => _busy = false);
      if (!ok) {
        _snack(
          'Not found yet. Toggle "jhappto Food Guard" ON and confirm the dialog.',
        );
        return;
      }
      setState(() => _step++);
      return;
    }

    if (step.isOpenBattery) {
      await PermissionService.requestIgnoreBatteryOptimization();
      _goHome();
      return;
    }

    if (_step < _steps.length - 1) {
      setState(() => _step++);
    }
  }

  void _goHome() {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const HomeScreen()),
    );
  }

  void _snack(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), duration: const Duration(seconds: 3)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final step = _steps[_step];
    final theme = Theme.of(context);

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(28, 24, 28, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: List.generate(_steps.length, (i) {
                  return AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    margin: const EdgeInsets.only(right: 6),
                    width: i == _step ? 28 : 8,
                    height: 8,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(4),
                      color: i <= _step
                          ? theme.colorScheme.primary
                          : theme.colorScheme.primary.withOpacity(0.2),
                    ),
                  );
                }),
              ),
              const Spacer(),
              Text(step.emoji, style: const TextStyle(fontSize: 72)),
              const SizedBox(height: 20),
              Text(step.title, style: theme.textTheme.displayLarge?.copyWith(height: 1.1)),
              const SizedBox(height: 20),
              Text(step.body, style: theme.textTheme.bodyLarge),
              const Spacer(),
              ElevatedButton(
                onPressed: _busy ? null : _handleCta,
                child: _busy
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                      )
                    : Text(step.cta),
              ),
              if (step.canSkip) ...[
                const SizedBox(height: 12),
                OutlinedButton(
                  onPressed: _goHome,
                  child: const Text('Skip for now'),
                ),
              ],
              if (step.isCheck) ...[
                const SizedBox(height: 12),
                Center(
                  child: TextButton(
                    onPressed: PermissionService.openAccessibilitySettings,
                    child: Text(
                      'Reopen Settings',
                      style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.primary),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _Step {
  final String emoji;
  final String title;
  final String body;
  final String cta;
  final bool isOpenSettings;
  final bool isCheck;
  final bool isOpenBattery;
  final bool canSkip;

  const _Step({
    required this.emoji,
    required this.title,
    required this.body,
    required this.cta,
    this.isOpenSettings = false,
    this.isCheck = false,
    this.isOpenBattery = false,
    this.canSkip = false,
  });
}
