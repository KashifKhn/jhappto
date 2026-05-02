import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'screens/warning_screen.dart';

/// This is the entry point used by WarningActivity.
///
/// WarningActivity is a SEPARATE FlutterActivity with its own engine.
/// It needs its own main() that boots directly into WarningScreen,
/// bypassing the normal AppEntry / onboarding flow.
///
/// In AndroidManifest, WarningActivity will set:
///   android:name=".WarningActivity"
/// and the FlutterActivity will point to this via:
///   meta-data: "io.flutter.app.android.SplashScreenUntilFirstFrame" → true
///
/// How to wire this up:
///   1. In your android/app/build.gradle, the default entrypoint is "main".
///   2. WarningActivity overrides getCachedEngineId() to use a separate
///      engine OR we use a custom DartEntrypoint.
///
/// See WarningActivity.kt — it overrides getDartEntrypointFunctionName()
/// to return "warningMain", which points here.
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
