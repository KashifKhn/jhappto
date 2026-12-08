import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:jhappto/main.dart';

/// Device-only smoke test. Run with:
///   flutter test integration_test -d <device-id>
///
/// It deliberately asserts only the shell: permission and interception
/// behaviour depends on the state of the physical device.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('app boots', (tester) async {
    await tester.pumpWidget(const JhapptoApp());
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byType(MaterialApp), findsOneWidget);
  });
}
