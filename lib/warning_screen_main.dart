import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'screens/warning_screen.dart';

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
