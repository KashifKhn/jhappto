import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jhappto/main.dart';
import 'package:jhappto/screens/privacy_screen.dart';

void main() {
  testWidgets('privacy screen renders consistently', (tester) async {
    tester.view.physicalSize = const Size(1080, 1920);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        theme: JhapptoTheme.build(),
        home: const PrivacyScreen(),
      ),
    );
    await tester.pumpAndSettle();

    await expectLater(
      find.byType(PrivacyScreen),
      matchesGoldenFile('goldens/privacy_screen.png'),
    );
  });
}
