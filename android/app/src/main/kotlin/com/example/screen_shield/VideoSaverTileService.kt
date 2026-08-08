package com.example.screen_shield

import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.os.Build
import android.provider.Settings
import android.service.quicksettings.Tile
import android.service.quicksettings.TileService

class VideoSaverTileService : TileService() {

    companion object {
        fun updateTileState(context: Context) {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
                try {
                    requestListeningState(context, ComponentName(context, VideoSaverTileService::class.java))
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

        val isVideoModeActive = OverlayService.instance?.currentMode == "MODE_VIDEO"

        if (isVideoModeActive) {
            stopService(Intent(this, OverlayService::class.java))
        } else {
            if (!Settings.canDrawOverlays(this)) {
                openApp()
                return
            }

            val prefs = getSharedPreferences("ScreenShieldPrefs", Context.MODE_PRIVATE)
            val forceWakeLock = prefs.getBoolean("video_force_wakelock", false)
            val screenTech = prefs.getString("video_screen_tech", "oled") ?: "oled"

            val intent = Intent(this, OverlayService::class.java).apply {
                putExtra("MODE", "MODE_VIDEO")
                putExtra("FORCE_WAKELOCK", forceWakeLock)
                putExtra("SCREEN_TECH", screenTech)
            }
            startService(intent)
        }

        updateTileState(this)
        PeepTileService.updateTileState(this)
    }

    private fun updateTileVisuals() {
        val tile = qsTile ?: return
        val isVideoModeActive = OverlayService.instance?.currentMode == "MODE_VIDEO"

        tile.state = if (isVideoModeActive) Tile.STATE_ACTIVE else Tile.STATE_INACTIVE
        tile.label = "Video Saver"
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            tile.subtitle = if (isVideoModeActive) "Active" else "Off"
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
}