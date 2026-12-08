import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jhappto/screens/warning_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const warningChannel = MethodChannel('dev.kashifkhan.jhappto/warning');

  final dismissCalls = <String>[];

  setUp(() {
    dismissCalls.clear();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(warningChannel, (call) async {
      dismissCalls.add(call.method);
      if (call.method == 'getInterceptedApp') {
        return <String, String>{
          'packageName': 'com.talabat',
          'appName': 'Talabat'
        };
      }
      return null;
    });
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(warningChannel, null);
  });

  // The video asset cannot load under flutter_test, so this exercises the
  // same path as a missing or corrupt asset on a real device.
  testWidgets('buttons appear even when the video never loads', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: WarningScreen()));
    await tester.pump();

    expect(find.text("Okay, I'll cook 🍳"), findsNothing);

    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();

    expect(find.text("Okay, I'll cook 🍳"), findsOneWidget);
    expect(find.textContaining('15-min bypass'), findsOneWidget);
  });

  testWidgets('dismiss reaches the platform channel', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: WarningScreen()));
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();

    await tester.tap(find.text("Okay, I'll cook 🍳"));
    await tester.pump();

    expect(dismissCalls, contains('dismissWarning'));
  });

  testWidgets('bypass starts a cooldown', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: WarningScreen()));
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();

    await tester.tap(find.textContaining('15-min bypass'));
    await tester.pump();

    expect(dismissCalls, contains('startCooldown'));
  });
}
