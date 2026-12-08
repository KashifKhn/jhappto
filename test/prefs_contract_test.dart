import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:jhappto/services/prefs_keys.dart';

/// The Dart and Kotlin sides must agree on every key; a typo only shows up as
/// silently missing data at runtime, which is very hard to debug on a phone.
void main() {
  final kotlin = File(
    'android/app/src/main/kotlin/dev/kashifkhan/jhappto/Prefs.kt',
  ).readAsStringSync();

  for (final key in PrefsKeys.all) {
    test('Kotlin exposes flutter.$key', () {
      expect(
        kotlin.contains('"flutter.$key"'),
        isTrue,
        reason: 'Prefs.kt is missing the key "$key"',
      );
    });
  }
}
