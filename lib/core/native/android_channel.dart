import 'package:flutter/services.dart';

class AndroidChannel {
  static const MethodChannel _channel = MethodChannel('com.screenshield/overlay');

  // Callback to inform UI state when native overlay is closed via trash can
  static Function()? onOverlayDestroyed;

  static void initializeListeners() {
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'onOverlayDestroyed') {
        onOverlayDestroyed?.call();
      }
    });
  }

  // --- OVERLAY PERMISSION METHODS ---
  static Future<bool> checkOverlayPermission() async {
    final bool? isGranted = await _channel.invokeMethod('checkOverlayPermission');
    return isGranted ?? false;
  }

  static Future<void> requestOverlayPermission() async {
    await _channel.invokeMethod('requestOverlayPermission');
  }

  static Future<bool> checkBatteryOptimization() async {
    final bool? isIgnoring = await _channel.invokeMethod('checkBatteryOptimization');
    return isIgnoring ?? true;
  }

  static Future<void> requestBatteryOptimization() async {
    await _channel.invokeMethod('requestBatteryOptimization');
  }

  // --- VIDEO SAVER ---
  static Future<bool> startVideoSaver({
    required bool forceWakeLock,
    required String screenTech, // 'oled' or 'lcd'
  }) async {
    final bool? success = await _channel.invokeMethod('startVideoSaver', {
      'forceWakeLock': forceWakeLock,
      'screenTech': screenTech,
    });
    return success ?? false;
  }

  // --- PEEP PROTECTION ---
  static Future<void> updatePeepStyle(bool isInteractive) async {
    await _channel.invokeMethod('updatePeepStyle', {'isInteractive': isInteractive});
  }

  static Future<bool> startPeepProtection({
    required double opacity,
    required bool isInteractive,
    required bool useUltraMode, // NEW: Added for God Mode
  }) async {
    if (!await checkOverlayPermission()) {
      await requestOverlayPermission();
      return false;
    }
    final bool? success = await _channel.invokeMethod('startPeepProtection', {
      'opacity': opacity,
      'isInteractive': isInteractive,
      'useUltraMode': useUltraMode, // NEW: Pass user choice to Kotlin
    });
    return success ?? false;
  }

  static Future<void> updateOpacity(double opacity) async {
    await _channel.invokeMethod('updateOpacity', {'opacity': opacity});
  }

  static Future<void> updateWakeLock({required bool forceWakeLock}) async {
    await _channel.invokeMethod('updateWakeLock', {'forceWakeLock': forceWakeLock});
  }

  static Future<void> stopOverlay() async {
    await _channel.invokeMethod('stopOverlay');
  }

  // --- USAGE PERMISSION & APPS ---
  static Future<bool> checkUsagePermission() async {
    final bool? isGranted = await _channel.invokeMethod('checkUsagePermission');
    return isGranted ?? false;
  }

  static Future<void> requestUsagePermission() async {
    await _channel.invokeMethod('requestUsagePermission');
  }

  static Future<void> updateTargetApps(List<String> packageNames) async {
    await _channel.invokeMethod('updateTargetApps', {'apps': packageNames});
  }

  static Future<List<dynamic>> getLaunchableApps() async {
    final result = await _channel.invokeMethod('getLaunchableApps');
    return result as List<dynamic>;
  }

  // --- ACCESSIBILITY (ULTRA MODE) ---
  static Future<bool> checkAccessibilityStatus() async {
    final bool? isGranted = await _channel.invokeMethod('isAccessibilityEnabled');
    return isGranted ?? false;
  }

  static Future<void> openAccessibilitySettings() async {
    await _channel.invokeMethod('openAccessibilitySettings');
  }

  static Future<void> syncTileSettings({
    required bool useUltraMode,
    required bool isInteractive,
    required double standardOpacity,
    required double ultraOpacity,
  }) async {
    await _channel.invokeMethod('syncTileSettings', {
      'useUltraMode': useUltraMode,
      'isInteractive': isInteractive,
      'standardOpacity': standardOpacity,
      'ultraOpacity': ultraOpacity,
    });
  }
}