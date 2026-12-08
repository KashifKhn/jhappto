import 'package:flutter_test/flutter_test.dart';
import 'package:jhappto/services/disclosure_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('is not accepted by default', () async {
    expect(await DisclosureService.isAccepted(), isFalse);
  });

  test('persists acceptance', () async {
    await DisclosureService.accept();
    expect(await DisclosureService.isAccepted(), isTrue);
  });

  test('reset brings the gate back', () async {
    await DisclosureService.accept();
    await DisclosureService.reset();
    expect(await DisclosureService.isAccepted(), isFalse);
  });
}
