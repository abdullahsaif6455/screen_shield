import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../../core/native/android_channel.dart';

enum WakeLockMode { keepAwake, allowSleep }
enum ScreenTech { oled, lcd }

class VideoSaverState extends ChangeNotifier {
  WakeLockMode _selectedMode = WakeLockMode.allowSleep;
  ScreenTech _screenTech = ScreenTech.oled;
  bool _isServiceRunning = false;

  WakeLockMode get selectedMode => _selectedMode;
  ScreenTech get screenTech => _screenTech;
  bool get isServiceRunning => _isServiceRunning;

  VideoSaverState() {
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    final modeString = prefs.getString('video_wakelock_mode') ?? 'allowSleep';
    _selectedMode = modeString == 'keepAwake' ? WakeLockMode.keepAwake : WakeLockMode.allowSleep;

    final techString = prefs.getString('video_screen_tech') ?? 'oled';
    _screenTech = techString == 'lcd' ? ScreenTech.lcd : ScreenTech.oled;

    notifyListeners();
  }

  Future<void> setMode(WakeLockMode mode) async {
    _selectedMode = mode;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('video_wakelock_mode', mode == WakeLockMode.keepAwake ? 'keepAwake' : 'allowSleep');

    if (_isServiceRunning) {
      await AndroidChannel.updateWakeLock(forceWakeLock: _selectedMode == WakeLockMode.keepAwake);
    }
  }

  Future<void> setScreenTech(ScreenTech tech) async {
    _screenTech = tech;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('video_screen_tech', tech == ScreenTech.lcd ? 'lcd' : 'oled');

    // If running, restart the service to apply the new hardware brightness rules
    if (_isServiceRunning) {
      await toggleService();
      await toggleService();
    }
  }

  Future<void> toggleService() async {
    if (_isServiceRunning) {
      await AndroidChannel.stopOverlay();
      _isServiceRunning = false;
    } else {
      final success = await AndroidChannel.startVideoSaver(
        forceWakeLock: _selectedMode == WakeLockMode.keepAwake,
        screenTech: _screenTech == ScreenTech.lcd ? 'lcd' : 'oled',
      );
      _isServiceRunning = success;
    }
    notifyListeners();
  }
}