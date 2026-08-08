package com.example.screen_shield

import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.os.Build
import android.provider.Settings
import android.service.quicksettings.Tile
import android.service.quicksettings.TileService

class PeepTileService : TileService() {

    companion object {
        fun updateTileState(context: Context) {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
                try {
                    requestListeningState(context, ComponentName(context, PeepTileService::class.java))
                } catch (e: Exception) {
                    e.printStackTrace()
                }
            }
        }
    }

    override fun onStartListening() {
        super.onStartListening()
        updateTileVisuals()
    }

    override fun onClick() {
        super.onClick()

        val isPeepActive = (OverlayService.instance?.currentMode == "MODE_PEEP") ||
                (ShieldAccessibilityService.instance?.fullShieldView != null)

        if (isPeepActive) {
            // TURN OFF
            ShieldAccessibilityService.instance?.hidePeepProtection()
            if (OverlayService.instance?.currentMode == "MODE_PEEP") {
                stopService(Intent(this, OverlayService::class.java))
            }
        } else {
            // TURN ON
            if (!Settings.canDrawOverlays(this)) {
                openApp()
                return
            }

            // Read the synchronized settings (with first-time defaults applied)
            val prefs = getSharedPreferences("ScreenShieldPrefs", Context.MODE_PRIVATE)
            val useUltraMode = prefs.getBoolean("peep_use_ultra_mode", false) // Default: Standard
            val isInteractive = prefs.getBoolean("peep_is_interactive", false) // Default: Full Screen

            val opacity = if (useUltraMode) {
                prefs.getFloat("peep_ultra_opacity", 0.56f) // Default Ultra Opacity
            } else {
                prefs.getFloat("peep_standard_opacity", 0.85f) // Default Standard Opacity
            }

            // Launch the correct mode based on user's saved preferences
            if (useUltraMode && isAccessibilityServiceEnabled()) {
                ShieldAccessibilityService.instance?.showPeepProtection(opacity, isInteractive)
            } else {
                val intent = Intent(this, OverlayService::class.java).apply {
                    putExtra("MODE", "MODE_PEEP")
                    putExtra("OPACITY", opacity)
                    putExtra("IS_INTERACTIVE", isInteractive)
                }
                startService(intent)
            }
        }
        updateTileState(this)
    }

    private fun updateTileVisuals() {
        val tile = qsTile ?: return
        val isPeepActive = (OverlayService.instance?.currentMode == "MODE_PEEP") ||
                (ShieldAccessibilityService.instance?.fullShieldView != null)

        tile.state = if (isPeepActive) Tile.STATE_ACTIVE else Tile.STATE_INACTIVE
        tile.label = "Peep Shield"
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            tile.subtitle = if (isPeepActive) "Active" else "Off"
        }
        tile.updateTile()
    }

    private fun openApp() {
        val intent = Intent(this, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_NEW_TASK
        }
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
            startActivityAndCollapse(intent)
        } else {
            @Suppress("DEPRECATION")
            startActivityAndCollapse(intent)
        }
    }

    private fun isAccessibilityServiceEnabled(): Boolean {
        var accessibilityEnabled = 0
        val service = "$packageName/${ShieldAccessibilityService::class.java.canonicalName}"
        try {
            accessibilityEnabled = Settings.Secure.getInt(contentResolver, Settings.Secure.ACCESSIBILITY_ENABLED)
        } catch (e: Settings.SettingNotFoundException) { }

        if (accessibilityEnabled == 1) {
            val settingValue = Settings.Secure.getString(contentResolver, Settings.Secure.ENABLED_ACCESSIBILITY_SERVICES)
            if (settingValue != null) {
                val split = android.text.TextUtils.split(settingValue, ":")
                for (s in split) {
                    if (s.equals(service, ignoreCase = true)) return true
                }
            }
        }
        return false
    }
}