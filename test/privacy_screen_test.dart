import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jhappto/main.dart';
import 'package:jhappto/screens/privacy_screen.dart';
import 'package:jhappto/services/app_config.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('dev.kashifkhan.jhappto/permissions');

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
  });

  Future<void> pumpPrivacy(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 1920);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(theme: JhapptoTheme.build(), home: const PrivacyScreen()),
    );
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView), const Offset(0, -2000));
    await tester.pumpAndSettle();
  }

  testWidgets('shows the version reported by the platform', (tester) async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'getAppVersion') {
        return '2.3.4 (56)';
      }
      return null;
    });

    await pumpPrivacy(tester);

    expect(find.text('jhappto 2.3.4 (56) · Android only'), findsOneWidget);
  });

  testWidgets('falls back when the platform channel is unavailable',
      (tester) async {
    await pumpPrivacy(tester);

    expect(
      find.text('jhappto ${AppConfig.version} · Android only'),
      findsOneWidget,
    );
  });
}
