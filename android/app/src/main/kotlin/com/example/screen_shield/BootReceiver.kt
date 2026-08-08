package com.example.screen_shield

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.os.Build

class BootReceiver : BroadcastReceiver() {

    override fun onReceive(context: Context, intent: Intent) {

        if (intent.action == Intent.ACTION_BOOT_COMPLETED || intent.action == "android.intent.action.QUICKBOOT_POWERON") {

            val prefs = context.getSharedPreferences("ScreenShieldPrefs", Context.MODE_PRIVATE)
            val targetApps = prefs.getStringSet("target_apps", emptySet()) ?: emptySet()

            if (targetApps.isNotEmpty()) {

                AppMonitorService.targetPackages.clear()
                AppMonitorService.targetPackages.addAll(targetApps)

                val monitorIntent = Intent(context, AppMonitorService::class.java)
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                    context.startForegroundService(monitorIntent)
                } else {
                    context.startService(monitorIntent)
                }
            }
        }
    }
}