package com.example.screen_shield

import android.app.AppOpsManager
import android.content.Context
import android.content.Intent
import android.text.TextUtils
import android.net.Uri
import android.os.Build
import android.os.PowerManager
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val CHANNEL = "com.screenshield/overlay"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        val channel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)

        OverlayService.onOverlayDestroyedListener = {
            runOnUiThread {
                channel.invokeMethod("onOverlayDestroyed", null)
            }
        }

        channel.setMethodCallHandler { call, result ->
            when (call.method) {

                // --- OVERLAY PERMISSIONS ---
                "checkOverlayPermission" -> {
                    result.success(checkOverlayPermission())
                }
                "requestOverlayPermission" -> {
                    requestOverlayPermission()
                    result.success(null)
                }

                "checkBatteryOptimization" -> {
                    val powerManager = getSystemService(Context.POWER_SERVICE) as PowerManager
                    val isIgnoring = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                        powerManager.isIgnoringBatteryOptimizations(packageName)
                    } else {
                        true
                    }
                    result.success(isIgnoring)
                }

                "requestBatteryOptimization" -> {
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                        val intent = Intent(Settings.ACTION_REQUEST_IGNORE_BATTERY_OPTIMIZATIONS).apply {
                            data = Uri.parse("package:$packageName")
                        }
                        startActivity(intent)
                    }
                    result.success(true)
                }

                // --- ACCESSIBILITY ROUTING (NEW) ---
                "isAccessibilityEnabled" -> {
                    result.success(isAccessibilityServiceEnabled())
                }
                "openAccessibilitySettings" -> {
                    val intent = Intent(Settings.ACTION_ACCESSIBILITY_SETTINGS)
                    intent.flags = Intent.FLAG_ACTIVITY_NEW_TASK
                    startActivity(intent)
                    result.success(true)
                }

                "syncTileSettings" -> {
                    val useUltraMode = call.argument<Boolean>("useUltraMode") ?: false
                    val isInteractive = call.argument<Boolean>("isInteractive") ?: false
                    val standardOpacity = call.argument<Double>("standardOpacity")?.toFloat() ?: 0.85f
                    val ultraOpacity = call.argument<Double>("ultraOpacity")?.toFloat() ?: 0.56f

                    val prefs = getSharedPreferences("ScreenShieldPrefs", Context.MODE_PRIVATE)
                    prefs.edit()
                        .putBoolean("peep_use_ultra_mode", useUltraMode)
                        .putBoolean("peep_is_interactive", isInteractive)
                        .putFloat("peep_standard_opacity", standardOpacity)
                        .putFloat("peep_ultra_opacity", ultraOpacity)
                        .apply()

                    result.success(true)
                }

                // --- OVERLAY CONTROLS ---
                "startVideoSaver" -> {
                    if (checkOverlayPermission()) {
                        val forceWakeLock = call.argument<Boolean>("forceWakeLock") ?: false
                        val screenTech = call.argument<String>("screenTech") ?: "oled"

                        val intent = Intent(this, OverlayService::class.java).apply {
                            putExtra("MODE", "MODE_VIDEO")
                            putExtra("FORCE_WAKELOCK", forceWakeLock)
                            putExtra("SCREEN_TECH", screenTech) // Send to OverlayService
                        }
                        startService(intent)
                        result.success(true)
                    } else {
                        requestOverlayPermission()
                        result.success(false)
                    }
                }
                "updatePeepStyle" -> {
                    val isInteractive = call.argument<Boolean>("isInteractive") ?: false
                    val prefs = getSharedPreferences("ScreenShieldPrefs", Context.MODE_PRIVATE)
                    prefs.edit().putBoolean("peep_is_interactive", isInteractive).apply()
                    result.success(null)
                }

                "startPeepProtection" -> {
                    if (checkOverlayPermission()) {
                        val opacity = call.argument<Double>("opacity")?.toFloat() ?: 0.85f
                        val isInteractive = call.argument<Boolean>("isInteractive") ?: false
                        // NEW: Read the user's chosen mode from Flutter
                        val useUltraMode = call.argument<Boolean>("useUltraMode") ?: false

                        if (useUltraMode && isAccessibilityServiceEnabled()) {
                            // ULTRA MODE (Trusted Pass-Through)
                            ShieldAccessibilityService.instance?.showPeepProtection(opacity, isInteractive)
                            result.success(true)
                        } else {
                            // STANDARD MODE (Regular Overlay)
                            val intent = Intent(this, OverlayService::class.java).apply {
                                putExtra("MODE", "MODE_PEEP")
                                putExtra("OPACITY", opacity)
                                putExtra("IS_INTERACTIVE", isInteractive)
                            }
                            startService(intent)
                            result.success(true)
                        }
                    } else {
                        requestOverlayPermission()
                        result.success(false)
                    }
                }
                "updateOpacity" -> {
                    val opacity = call.argument<Double>("opacity")?.toFloat() ?: 0.85f

                    // 1. Save directly to Android's Native SharedPreferences
                    val prefs = getSharedPreferences("ScreenShieldPrefs", Context.MODE_PRIVATE)
                    prefs.edit().putFloat("peep_opacity", opacity).apply()

                    // 2. Update whichever live overlay is currently active
                    if (ShieldAccessibilityService.instance != null) {
                        ShieldAccessibilityService.instance?.updateOpacity(opacity)
                    } else {
                        OverlayService.instance?.updateOpacity(opacity)
                    }

                    result.success(null)
                }
                "updateWakeLock" -> {
                    val forceWakeLock = call.argument<Boolean>("forceWakeLock") ?: false
                    if (forceWakeLock) {
                        OverlayService.instance?.acquireWakeLock()
                    } else {
                        OverlayService.instance?.releaseWakeLock()
                    }
                    result.success(null)
                }
                "stopOverlay" -> {
                    // Stop both just to be absolutely certain the screen is cleared
                    ShieldAccessibilityService.instance?.hidePeepProtection()
                    stopService(Intent(this, OverlayService::class.java))
                    result.success(true)
                }

                // --- CUSTOM APP DETECTOR BRIDGE ---
                "getLaunchableApps" -> {
                    Thread {
                        val pm = packageManager
                        val intent = Intent(Intent.ACTION_MAIN, null).apply {
                            addCategory(Intent.CATEGORY_LAUNCHER)
                        }
                        val apps = pm.queryIntentActivities(intent, 0)

                        val resultList = mutableListOf<Map<String, Any>>()
                        for (resolveInfo in apps) {
                            val packageName = resolveInfo.activityInfo.packageName
                            val name = resolveInfo.loadLabel(pm).toString()

                            val iconDrawable = resolveInfo.loadIcon(pm)
                            val bitmap = getBitmapFromDrawable(iconDrawable)

                            // Compress icon natively to prevent memory crashes across the bridge
                            val scaledBitmap = android.graphics.Bitmap.createScaledBitmap(bitmap, 72, 72, true)
                            val stream = java.io.ByteArrayOutputStream()
                            scaledBitmap.compress(android.graphics.Bitmap.CompressFormat.PNG, 100, stream)

                            resultList.add(
                                mapOf(
                                    "name" to name,
                                    "package" to packageName,
                                    "icon" to stream.toByteArray()
                                )
                            )
                        }

                        // Deduplicate and sort alphabetically natively
                        val distinctApps = resultList
                            .distinctBy { it["package"] }
                            .sortedBy { (it["name"] as String).lowercase() }

                        runOnUiThread {
                            result.success(distinctApps)
                        }
                    }.start()
                }

                "updateTargetApps" -> {
                    val appList = call.argument<List<String>>("apps") ?: emptyList()
                    AppMonitorService.targetPackages.clear()
                    AppMonitorService.targetPackages.addAll(appList)

                    val prefs = getSharedPreferences("ScreenShieldPrefs", Context.MODE_PRIVATE)
                    prefs.edit().putStringSet("target_apps", appList.toSet()).apply()

                    if (appList.isNotEmpty()) {
                        val monitorIntent = Intent(this, AppMonitorService::class.java)
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                            startForegroundService(monitorIntent)
                        } else {
                            startService(monitorIntent)
                        }
                    } else {
                        stopService(Intent(this, AppMonitorService::class.java))
                    }
                    result.success(true)
                }

                "requestUsagePermission" -> {
                    val intent = Intent(Settings.ACTION_USAGE_ACCESS_SETTINGS)
                    startActivity(intent)
                    result.success(true)
                }
                "checkUsagePermission" -> {
                    result.success(checkUsageStatsPermission())
                }

                else -> result.notImplemented()
            }
        }
    }

    // --- HELPER FUNCTIONS ---

    // NEW: Checks if the user has manually enabled our specific Accessibility Service
    private fun isAccessibilityServiceEnabled(): Boolean {
        var accessibilityEnabled = 0
        val service = "${packageName}/${ShieldAccessibilityService::class.java.canonicalName}"
        try {
            accessibilityEnabled = Settings.Secure.getInt(
                contentResolver,
                android.provider.Settings.Secure.ACCESSIBILITY_ENABLED
            )
        } catch (e: Settings.SettingNotFoundException) { }

        if (accessibilityEnabled == 1) {
            val settingValue = Settings.Secure.getString(
                contentResolver,
                Settings.Secure.ENABLED_ACCESSIBILITY_SERVICES
            )
            if (settingValue != null) {
                val split = TextUtils.split(settingValue, ":")
                for (s in split) {
                    if (s.equals(service, ignoreCase = true)) {
                        return true
                    }
                }
            }
        }
        return false
    }

    private fun getBitmapFromDrawable(drawable: android.graphics.drawable.Drawable): android.graphics.Bitmap {
        if (drawable is android.graphics.drawable.BitmapDrawable) {
            return drawable.bitmap
        }
        val bitmap = android.graphics.Bitmap.createBitmap(
            drawable.intrinsicWidth.coerceAtLeast(1),
            drawable.intrinsicHeight.coerceAtLeast(1),
            android.graphics.Bitmap.Config.ARGB_8888
        )
        val canvas = android.graphics.Canvas(bitmap)
        drawable.setBounds(0, 0, canvas.width, canvas.height)
        drawable.draw(canvas)
        return bitmap
    }

    private fun checkOverlayPermission(): Boolean {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            Settings.canDrawOverlays(this)
        } else {
            true
        }
    }

    private fun requestOverlayPermission() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            val intent = Intent(
                Settings.ACTION_MANAGE_OVERLAY_PERMISSION,
                Uri.parse("package:$packageName")
            )
            startActivity(intent)
        }
    }

    private fun checkUsageStatsPermission(): Boolean {
        val appOps = getSystemService(Context.APP_OPS_SERVICE) as AppOpsManager
        val mode = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            appOps.unsafeCheckOpNoThrow(AppOpsManager.OPSTR_GET_USAGE_STATS, android.os.Process.myUid(), packageName)
        } else {
            @Suppress("DEPRECATION")
            appOps.checkOpNoThrow(AppOpsManager.OPSTR_GET_USAGE_STATS, android.os.Process.myUid(), packageName)
        }
        return mode == AppOpsManager.MODE_ALLOWED
    }
}