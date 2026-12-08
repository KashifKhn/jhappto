import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jhappto/main.dart';
import 'package:jhappto/screens/disclosure_screen.dart';
import 'package:jhappto/screens/onboarding_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const permissionChannel = MethodChannel('dev.kashifkhan.jhappto/permissions');

  void mockPermissions({required bool accessibility, required bool overlay}) {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(permissionChannel, (call) async {
      switch (call.method) {
        case 'isAccessibilityEnabled':
          return accessibility;
        case 'canDrawOverlays':
          return overlay;
        case 'getKnownFoodApps':
          return <Map<String, String>>[];
        default:
          return null;
      }
    });
  }

  void acceptedDisclosure() {
    SharedPreferences.setMockInitialValues({
      'flutter.jhappto_disclosure_accepted': true,
    });
  }

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(permissionChannel, null);
  });

  testWidgets('renders app shell', (tester) async {
    SharedPreferences.setMockInitialValues({});
    mockPermissions(accessibility: false, overlay: false);
    await tester.pumpWidget(const JhapptoApp());
    expect(find.byType(MaterialApp), findsOneWidget);
  });

  testWidgets('shows the standalone disclosure before onboarding',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    mockPermissions(accessibility: false, overlay: false);
    await tester.pumpWidget(const JhapptoApp());
    await tester.pumpAndSettle();

    expect(find.byType(DisclosureScreen), findsOneWidget);
    expect(find.byType(OnboardingScreen), findsNothing);
    expect(find.text('Agree and continue'), findsOneWidget);
  });

  testWidgets('onboards when accessibility is granted but overlay is not',
      (tester) async {
    acceptedDisclosure();
    mockPermissions(accessibility: true, overlay: false);
    await tester.pumpWidget(const JhapptoApp());
    await tester.pumpAndSettle();

    expect(find.byType(OnboardingScreen), findsOneWidget);
  });
}
