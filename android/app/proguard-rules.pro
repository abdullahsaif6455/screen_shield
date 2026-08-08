# Preserve Flutter Native Interfaces
-keep class io.flutter.app.** { *; }
-keep class io.flutter.plugin.** { *; }
-keep class io.flutter.util.** { *; }
-keep class io.flutter.view.** { *; }
-keep class io.flutter.embedding.** { *; }

# Preserve Native Services so Android can launch them
-keep class com.example.screen_shield.OverlayService { *; }
-keep class com.example.screen_shield.ShieldAccessibilityService { *; }
-keep class com.example.screen_shield.AppMonitorService { *; }
-keep class com.example.screen_shield.BootReceiver { *; }
-keep class com.example.screen_shield.PeepTileService { *; }
-keep class com.example.screen_shield.VideoSaverTileService { *; }