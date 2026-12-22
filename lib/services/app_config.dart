/// Links and constants that need to be updated before a Play Store release.
class AppConfig {
  const AppConfig._();

  /// Host this at a public URL for the Play listing. The repository copy lives
  /// at PRIVACY.md and is served by GitHub as a readable page.
  static const privacyPolicyUrl =
      'https://github.com/KashifKhn/jhappto/blob/main/PRIVACY.md';

  static const sourceUrl = 'https://github.com/KashifKhn/jhappto';

  /// Fallback when the platform version channel is unavailable (tests,
  /// non-Android). Android reads the installed versionName/versionCode at
  /// runtime, so release builds follow the release tag automatically.
  static const version = '1.0.0 (1)';
}
