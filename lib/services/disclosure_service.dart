import 'package:shared_preferences/shared_preferences.dart';

import 'prefs_keys.dart';

/// The Play Store requires a prominent, standalone disclosure for
/// Accessibility use, with an explicit affirmative action. This gate runs
/// before onboarding and is stored locally.
class DisclosureService {
  static Future<bool> isAccepted() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(PrefsKeys.disclosureAccepted) ?? false;
  }

  static Future<void> accept() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(PrefsKeys.disclosureAccepted, true);
  }

  static Future<void> reset() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(PrefsKeys.disclosureAccepted);
  }
}
