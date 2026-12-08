import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// The picker resolves packages through PackageManager, which only sees
/// packages declared in <queries>. If the two lists drift, an app silently
/// disappears from the picker with no error anywhere.
void main() {
  final manifest =
      File('android/app/src/main/AndroidManifest.xml').readAsStringSync();
  final mainActivity = File(
    'android/app/src/main/kotlin/dev/kashifkhan/jhappto/MainActivity.kt',
  ).readAsStringSync();

  final queried = RegExp(r'<package android:name="([^"]+)"')
      .allMatches(manifest)
      .map((m) => m.group(1)!)
      .toSet();

  final listed =
      RegExp(r'KNOWN_FOOD_APPS = listOf\((.*?)\n        \)', dotAll: true)
          .firstMatch(mainActivity)!
          .group(1)!;
  final known =
      RegExp(r'"([^"]+)"').allMatches(listed).map((m) => m.group(1)!).toSet();

  test('every known food app is declared in <queries>', () {
    expect(known.difference(queried), isEmpty,
        reason:
            'in KNOWN_FOOD_APPS but missing from <queries> - will never appear in the picker');
  });

  test('every queried package is a known food app', () {
    expect(queried.difference(known), isEmpty,
        reason:
            'declared in <queries> but missing from KNOWN_FOOD_APPS - unused visibility');
  });

  test('lists are non-empty and free of duplicates', () {
    expect(known, isNotEmpty);
    final raw = RegExp(r'<package android:name="([^"]+)"')
        .allMatches(manifest)
        .map((m) => m.group(1)!)
        .toList();
    expect(raw.length, queried.length, reason: 'duplicate <package> entries');
  });
}
