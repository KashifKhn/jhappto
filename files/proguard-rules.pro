# jhappto ProGuard rules
#
# CRITICAL: The AccessibilityService class name must NOT be obfuscated.
# Android resolves it by the exact fully-qualified class name stored in
# Settings.Secure.ENABLED_ACCESSIBILITY_SERVICES.
# If the name changes after minification, the service check breaks.

-keep class dev.kashifkhan.jhappto.JhapptoAccessibilityService { *; }
-keep class dev.kashifkhan.jhappto.WarningActivity { *; }
-keep class dev.kashifkhan.jhappto.MainActivity { *; }
-keep class dev.kashifkhan.jhappto.BootReceiver { *; }

# Keep Flutter embedding
-keep class io.flutter.** { *; }
-keep class io.flutter.embedding.** { *; }

# Keep JSON parsing
-keep class org.json.** { *; }
