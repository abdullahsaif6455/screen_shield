import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:isolate';
import 'dart:typed_data';
import '../../domain/app_item.dart';
import '../../../../core/native/android_channel.dart';

enum PeepScope { entirePhone, specificApps }

class PeepState extends ChangeNotifier {
  PeepScope _scope = PeepScope.entirePhone;
  bool _isInteractive = false;
  bool _isServiceRunning = false;
  List<String> _selectedAppPackages = [];
  bool _isAccessibilityEnabled = false;

  // --- PROTECTION MODES & SEPARATE OPACITIES ---
  bool _useUltraMode = false;
  double _standardOpacity = 0.85;
  double _ultraOpacity = 0.56;

  List<AppItem> _cachedApps = [];
  bool _isAppsLoaded = false;

  // Getters
  PeepScope get scope => _scope;
  bool get isInteractive => _isInteractive;
  bool get isServiceRunning => _isServiceRunning;
  bool get isAccessibilityEnabled => _isAccessibilityEnabled;
  List<String> get selectedAppPackages => _selectedAppPackages;
  bool get useUltraMode => _useUltraMode;
  List<AppItem> get cachedApps => _cachedApps;
  bool get isAppsLoaded => _isAppsLoaded;

  // The active opacity automatically switches based on the current mode
  double get opacity => _useUltraMode ? _ultraOpacity : _standardOpacity;

  PeepState() {
    _loadSettings();
    _preFetchAppsBackground();
  }

  Future<void> _loadSettings() async {
    final prefs = await SharedPreferences.getInstance();

    // Load separate opacities and mode
    _standardOpacity = prefs.getDouble('peep_standard_opacity') ?? 0.85;
    _ultraOpacity = prefs.getDouble('peep_ultra_opacity') ?? 0.56;
    _useUltraMode = prefs.getBool('peep_use_ultra_mode') ?? false;
    _isInteractive = prefs.getBool('peep_is_interactive') ?? false;

    await AndroidChannel.updatePeepStyle(_isInteractive);
    await AndroidChannel.updateOpacity(opacity);

    final isSpecific = prefs.getBool('peep_specific_apps') ?? false;
    _scope = isSpecific ? PeepScope.specificApps : PeepScope.entirePhone;
    _selectedAppPackages = prefs.getStringList('peep_app_list') ?? [];

    if (_scope == PeepScope.specificApps && _selectedAppPackages.isNotEmpty) {
      await AndroidChannel.updateTargetApps(_selectedAppPackages);
    }

    _preFetchAppsBackground();
    _syncNativeTileSettings();
  }

  Future<void> _preFetchAppsBackground() async {
    try {
      final rawList = await AndroidChannel.getLaunchableApps();
      _cachedApps = await Isolate.run(() => _parseAppsInIsolate(rawList));
      _isAppsLoaded = true;
      notifyListeners();
    } catch (e) {
      debugPrint("Failed to pre-fetch apps: $e");
    }
  }

  static List<AppItem> _parseAppsInIsolate(List<dynamic> rawList) {
    return rawList.map((e) {
      final map = e as Map<dynamic, dynamic>;
      return AppItem(
        name: map['name'].toString(),
        packageName: map['package'].toString(),
        icon: map['icon'] as Uint8List,
      );
    }).toList();
  }

  // --- SETTINGS CONTROLS ---

  Future<void> setInteractive(bool isInteractive) async {
    _isInteractive = isInteractive;
    notifyListeners();
    _syncNativeTileSettings();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('peep_is_interactive', isInteractive);
    await AndroidChannel.updatePeepStyle(isInteractive);

    if (_isServiceRunning && _scope == PeepScope.entirePhone) {
      await _startNativeService();
    }
  }

  Future<void> setUseUltraMode(bool value) async {
    _useUltraMode = value;
    notifyListeners();
    _syncNativeTileSettings();

    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('peep_use_ultra_mode', value);

    if (_isServiceRunning && _scope == PeepScope.entirePhone) {
      await _startNativeService(); // Re-launch to apply the mode change
    }
  }

  Future<void> updateOpacity(double value) async {
    if (_useUltraMode) {
      _ultraOpacity = value;
    } else {
      _standardOpacity = value;
    }
    notifyListeners();
    _syncNativeTileSettings();

    final prefs = await SharedPreferences.getInstance();
    if (_useUltraMode) {
      await prefs.setDouble('peep_ultra_opacity', value);
    } else {
      await prefs.setDouble('peep_standard_opacity', value);
    }

    // Tell Android to update the live overlay
    await AndroidChannel.updateOpacity(value);
  }

  // --- SCOPE & APPS ---

  Future<bool> setScope(PeepScope newScope) async {
    if (newScope == PeepScope.specificApps) {
      final hasPermission = await AndroidChannel.checkUsagePermission();
      if (!hasPermission) {
        await AndroidChannel.requestUsagePermission();
        return false;
      }
    }

    if (_isServiceRunning) {
      await AndroidChannel.stopOverlay();
      _isServiceRunning = false;
    }

    _scope = newScope;
    notifyListeners();

    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('peep_specific_apps', _scope == PeepScope.specificApps);

    if (_scope == PeepScope.specificApps) {
      await AndroidChannel.updateTargetApps(_selectedAppPackages);
    } else {
      await AndroidChannel.updateTargetApps([]);
    }
    return true;
  }

  Future<void> saveSelectedApps(List<String> packages) async {
    _selectedAppPackages = packages;
    notifyListeners();

    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList('peep_app_list', _selectedAppPackages);

    if (_scope == PeepScope.specificApps) {
      await AndroidChannel.updateTargetApps(_selectedAppPackages);
    }
  }

  // --- SERVICE LIFECYCLE ---

  Future<void> toggleService() async {
    if (_scope == PeepScope.entirePhone) {
      if (_isServiceRunning) {
        await AndroidChannel.stopOverlay();
        _isServiceRunning = false;
      } else {
        await _startNativeService();
      }
    } else {
      // Specific Apps Mode handles starting via native monitoring
      if (_isServiceRunning) {
        await AndroidChannel.updateTargetApps([]);
        _isServiceRunning = false;
      } else {
        await AndroidChannel.updateTargetApps(_selectedAppPackages);
        _isServiceRunning = true;
      }
    }
    notifyListeners();
  }

  Future<void> _startNativeService() async {
    try {
      final success = await AndroidChannel.startPeepProtection(
        opacity: opacity,
        isInteractive: _isInteractive,
        useUltraMode: _useUltraMode,
      );
      if (success) {
        _isServiceRunning = true;
        notifyListeners();
      }
    } catch (e) {
      debugPrint("Error starting native overlay: $e");
    }
  }

  // --- ACCESSIBILITY ROUTING ---

  Future<void> checkAccessibilityStatus() async {
    try {
      _isAccessibilityEnabled = await AndroidChannel.checkAccessibilityStatus();
      notifyListeners();
    } catch (e) {
      debugPrint("Error checking accessibility: $e");
    }
  }

  Future<void> openAccessibilitySettings() async {
    try {
      await AndroidChannel.openAccessibilitySettings();
    } catch (e) {
      debugPrint("Error opening accessibility settings: $e");
    }
  }

  void _syncNativeTileSettings() {
    AndroidChannel.syncTileSettings(
      useUltraMode: _useUltraMode,
      isInteractive: _isInteractive,
      standardOpacity: _standardOpacity,
      ultraOpacity: _ultraOpacity,
    );
  }
}