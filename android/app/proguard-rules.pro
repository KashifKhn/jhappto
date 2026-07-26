# jhappto ProGuard rules
-keep class dev.kashifkhan.jhappto.JhapptoAccessibilityService { *; }
-keep class dev.kashifkhan.jhappto.WarningActivity { *; }
-keep class dev.kashifkhan.jhappto.MainActivity { *; }
-keep class io.flutter.** { *; }
-keep class io.flutter.embedding.** { *; }
-keep class org.json.** { *; }

# Flutter references Play Core deferred-component APIs that this app does not
# bundle; R8 fails the build on the missing classes unless they are ignored.
-dontwarn com.google.android.play.core.**
