package com.example.screen_shield // Ensure this matches your package name!

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.Service
import android.app.usage.UsageStatsManager
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.os.Build
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import android.provider.Settings
import androidx.core.app.NotificationCompat

class AppMonitorService : Service() {

    companion object {
        var isMonitoring = false
        var targetPackages = mutableListOf<String>()
        private var autoTriggeredByMonitor = false

        private var lastForegroundApp: String? = null
        private const val CHANNEL_ID = "ScreenShieldMonitorChannel"
        private const val NOTIFICATION_ID = 1001
    }

    private val handler = Handler(Looper.getMainLooper())
    private var usageStatsManager: UsageStatsManager? = null

    private val monitorRunnable = object : Runnable {
        override fun run() {
            if (isMonitoring && targetPackages.isNotEmpty()) {
                val foregroundApp = getForegroundApp()

                if (foregroundApp != null && targetPackages.contains(foregroundApp)) {
                    // Protected app detected -> Show Shield
                    if (OverlayService.instance?.currentMode != "MODE_PEEP" && ShieldAccessibilityService.instance?.fullShieldView == null) {
                        triggerPeepProtection()
                        autoTriggeredByMonitor = true
                    }
                } else {
                    // Left protected app -> Hide Shield, but keep Monitor Service ALIVE
                    if (autoTriggeredByMonitor) {
                        stopPeepProtection()
                        autoTriggeredByMonitor = false
                    }
                }
            }
            handler.postDelayed(this, 1000)
        }
    }

    override fun onCreate() {
        super.onCreate()
        usageStatsManager = getSystemService(Context.USAGE_STATS_SERVICE) as UsageStatsManager
        createNotificationChannel()
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        val notification = createNotification()

        // FOREGROUND SERVICE HARDENING: Android 14 requires explicit service types
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            startForeground(NOTIFICATION_ID, notification, ServiceInfo.FOREGROUND_SERVICE_TYPE_SPECIAL_USE)
        } else {
            startForeground(NOTIFICATION_ID, notification)
        }

        if (!isMonitoring) {
            isMonitoring = true
            handler.post(monitorRunnable)
        }
        return START_STICKY
    }

    private fun createNotificationChannel() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val channel = NotificationChannel(
                CHANNEL_ID,
                "Screen Shield App Monitor",
                NotificationManager.IMPORTANCE_LOW
            ).apply {
                description = "Monitors targeted apps for automatic Peep Protection activation."
            }
            val manager = getSystemService(NotificationManager::class.java)
            manager?.createNotificationChannel(channel)
        }
    }

    private fun createNotification(): Notification {
        return NotificationCompat.Builder(this, CHANNEL_ID)
            .setContentTitle("Screen Shield Protection Active")
            .setContentText("Monitoring protected applications in the background")
            .setSmallIcon(R.mipmap.ic_launcher)
            .setOngoing(true)
            .setPriority(NotificationCompat.PRIORITY_LOW)
            .build()
    }

    private fun getForegroundApp(): String? {
        val endTime = System.currentTimeMillis()
        val startTime = endTime - 2000

        val usageEvents = usageStatsManager?.queryEvents(startTime, endTime)
        val event = android.app.usage.UsageEvents.Event()

        while (usageEvents != null && usageEvents.hasNextEvent()) {
            usageEvents.getNextEvent(event)

            if (event.eventType == android.app.usage.UsageEvents.Event.ACTIVITY_RESUMED) {
                lastForegroundApp = event.packageName
            }
        }

        return lastForegroundApp
    }

    // SMART TRIGGERING: Routes between Ultra and Standard Mode dynamically
    private fun triggerPeepProtection() {
        val prefs = getSharedPreferences("ScreenShieldPrefs", Context.MODE_PRIVATE)
        val useUltraMode = prefs.getBoolean("peep_use_ultra_mode", false)
        val isInteractive = prefs.getBoolean("peep_is_interactive", false)

        if (useUltraMode && isAccessibilityServiceEnabled()) {
            val opacity = prefs.getFloat("peep_ultra_opacity", 0.56f)
            ShieldAccessibilityService.instance?.showPeepProtection(opacity, isInteractive)
        } else {
            val opacity = prefs.getFloat("peep_standard_opacity", 0.85f)
            val overlayIntent = Intent(this, OverlayService::class.java).apply {
                putExtra("MODE", "MODE_PEEP")
                putExtra("OPACITY", opacity)
                putExtra("IS_INTERACTIVE", isInteractive)
            }
            startService(overlayIntent)
        }
    }

    private fun stopPeepProtection() {
        ShieldAccessibilityService.instance?.hidePeepProtection()
        stopService(Intent(this, OverlayService::class.java))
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

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onDestroy() {
        isMonitoring = false
        autoTriggeredByMonitor = false
        handler.removeCallbacks(monitorRunnable)
        super.onDestroy()
    }
}