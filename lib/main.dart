import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'screens/disclosure_screen.dart';
import 'screens/home_screen.dart';
import 'screens/onboarding_screen.dart';
import 'screens/warning_screen.dart';
import 'services/disclosure_service.dart';
import 'services/permission_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  runApp(const JhapptoApp());
}

/// Entrypoint for [WarningActivity]. Must live in the root library: the
/// Flutter embedding resolves activity entrypoints against lib/main.dart only.
@pragma('vm:entry-point')
void warningMain() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  runApp(const WarningApp());
}

class WarningApp extends StatelessWidget {
  const WarningApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      debugShowCheckedModeBanner: false,
      home: WarningScreen(),
    );
  }
}

class JhapptoApp extends StatelessWidget {
  const JhapptoApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'jhappto',
      debugShowCheckedModeBanner: false,
      theme: JhapptoTheme.build(),
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [Locale('en')],
      home: const AppEntry(),
    );
  }
}

class AppEntry extends StatefulWidget {
  const AppEntry({super.key});

  @override
  State<AppEntry> createState() => _AppEntryState();
}

class _AppEntryState extends State<AppEntry> with WidgetsBindingObserver {
  bool? _setupComplete;
  bool? _disclosureAccepted;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _check();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _check();
    }
  }

  Future<void> _check() async {
    final accepted = await DisclosureService.isAccepted();
    if (!mounted) {
      return;
    }
    if (!accepted) {
      setState(() {
        _disclosureAccepted = false;
        _setupComplete = false;
      });
      return;
    }

    final results = await Future.wait([
      PermissionService.isAccessibilityServiceEnabled(),
      PermissionService.canDrawOverlays(),
    ]);
    if (mounted) {
      setState(() {
        _disclosureAccepted = true;
        _setupComplete = results[0] && results[1];
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_disclosureAccepted == false) {
      return DisclosureScreen(onAccepted: _check);
    }
    return switch (_setupComplete) {
      null => const Scaffold(
          backgroundColor: Color(0xFF0E0E0E),
          body: Center(child: CircularProgressIndicator()),
        ),
      true => const HomeScreen(),
      false => const OnboardingScreen(),
    };
  }
}

class JhapptoTheme {
  static ThemeData build() => ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF0E0E0E),
        colorScheme: const ColorScheme.dark(
          primary: Color(0xFFE84B2B),
          secondary: Color(0xFFF5A623),
          surface: Color(0xFF1A1A1A),
          error: Color(0xFFCF6679),
        ),
        textTheme: const TextTheme(
          displayLarge: TextStyle(
            fontSize: 36,
            fontWeight: FontWeight.w700,
            color: Colors.white,
            letterSpacing: -0.5,
          ),
          titleLarge: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w600,
            color: Colors.white,
          ),
          bodyLarge:
              TextStyle(fontSize: 16, color: Color(0xFFB0B0B0), height: 1.6),
          bodyMedium:
              TextStyle(fontSize: 14, color: Color(0xFF666666), height: 1.5),
          labelSmall: TextStyle(
            fontSize: 11,
            color: Color(0xFF444444),
            letterSpacing: 0.5,
          ),
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFFE84B2B),
            foregroundColor: Colors.white,
            minimumSize: const Size(double.infinity, 54),
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            textStyle:
                const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            elevation: 0,
          ),
        ),
        outlinedButtonTheme: OutlinedButtonThemeData(
          style: OutlinedButton.styleFrom(
            foregroundColor: const Color(0xFF666666),
            side: const BorderSide(color: Color(0xFF2A2A2A)),
            minimumSize: const Size(double.infinity, 54),
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            textStyle:
                const TextStyle(fontSize: 15, fontWeight: FontWeight.w500),
          ),
        ),
        snackBarTheme: SnackBarThemeData(
          backgroundColor: const Color(0xFF242424),
          contentTextStyle: const TextStyle(color: Colors.white, fontSize: 13),
          behavior: SnackBarBehavior.floating,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
        switchTheme: SwitchThemeData(
          thumbColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) {
              return const Color(0xFFE84B2B);
            }
            return const Color(0xFF444444);
          }),
          trackColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) {
              return const Color(0xFFE84B2B).withValues(alpha: 0.3);
            }
            return const Color(0xFF2A2A2A);
          }),
        ),
      );
}
