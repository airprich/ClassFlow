# Flutter embedding and plugins
-keep class io.flutter.app.** { *; }
-keep class io.flutter.plugin.** { *; }
-keep class io.flutter.util.** { *; }
-keep class io.flutter.view.** { *; }
-keep class io.flutter.** { *; }
-keep class io.flutter.embedding.** { *; }
-keep class io.flutter.plugins.** { *; }

# Classes referenced from AndroidManifest.xml and MethodChannel
-keep class com.classflow.classflow.MainActivity { *; }
-keep class com.classflow.classflow.widget.** { *; }
-keep class com.classflow.classflow.widget.WidgetEventReceiver { *; }

# Flutter deferred components reference Play Core only when it is present.
# The Play Core library is not bundled in this app, so silence R8 warnings.
-dontwarn com.google.android.play.core.**

# Keep annotations
-keepattributes *Annotation*
