package com.example.screen_shield

import android.accessibilityservice.AccessibilityService
import android.annotation.SuppressLint
import android.content.Context
import android.content.Intent
import android.graphics.Color
import android.graphics.PixelFormat
import android.os.Build
import android.view.Gravity
import android.view.MotionEvent
import android.view.View
import android.view.WindowManager
import android.widget.FrameLayout

class ShieldAccessibilityService : AccessibilityService() {

    private lateinit var windowManager: WindowManager

    // --- 3-Window Architecture Views ---
    var fullShieldView: View? = null
    private var topHandleView: View? = null
    private var bottomHandleView: View? = null

    private var bottomPillView: View? = null

    // --- 3-Window Architecture Params ---
    private lateinit var fullShieldParams: WindowManager.LayoutParams
    private lateinit var topHandleParams: WindowManager.LayoutParams
    private lateinit var bottomHandleParams: WindowManager.LayoutParams

    private var currentOpacity = 0.85f
    private var savedShieldY = -1
    private var savedShieldHeight = -1

    private val darknessMultiplier = 1.0f

    companion object {
        @SuppressLint("StaticFieldLeak")
        var instance: ShieldAccessibilityService? = null
    }

    override fun onServiceConnected() {
        super.onServiceConnected()
        instance = this
        windowManager = getSystemService(WINDOW_SERVICE) as WindowManager
    }

    override fun onAccessibilityEvent(event: android.view.accessibility.AccessibilityEvent?) {}

    override fun onInterrupt() {
        hidePeepProtection()
    }

    override fun onUnbind(intent: Intent?): Boolean {
        hidePeepProtection()
        instance = null
        return super.onUnbind(intent)
    }

    @SuppressLint("ClickableViewAccessibility")
    fun showPeepProtection(opacity: Float, isInteractive: Boolean) {
        hidePeepProtection()
        currentOpacity = opacity

        val layoutType = WindowManager.LayoutParams.TYPE_ACCESSIBILITY_OVERLAY

        if (!isInteractive) {
            fullShieldParams = WindowManager.LayoutParams(
                WindowManager.LayoutParams.MATCH_PARENT,
                WindowManager.LayoutParams.MATCH_PARENT,
                layoutType,
                WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE or
                        WindowManager.LayoutParams.FLAG_NOT_TOUCHABLE or
                        WindowManager.LayoutParams.FLAG_LAYOUT_IN_SCREEN or
                        WindowManager.LayoutParams.FLAG_LAYOUT_NO_LIMITS or
                        WindowManager.LayoutParams.FLAG_FULLSCREEN,
                PixelFormat.TRANSLUCENT
            ).apply {
                gravity = Gravity.TOP or Gravity.START
                x = 0
                y = 0
            }

            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
                fullShieldParams.layoutInDisplayCutoutMode = WindowManager.LayoutParams.LAYOUT_IN_DISPLAY_CUTOUT_MODE_SHORT_EDGES
            }

            fullShieldView = FrameLayout(this).apply {
                systemUiVisibility = (View.SYSTEM_UI_FLAG_IMMERSIVE_STICKY
                        or View.SYSTEM_UI_FLAG_LAYOUT_STABLE
                        or View.SYSTEM_UI_FLAG_LAYOUT_HIDE_NAVIGATION
                        or View.SYSTEM_UI_FLAG_LAYOUT_FULLSCREEN
                        or View.SYSTEM_UI_FLAG_HIDE_NAVIGATION
                        or View.SYSTEM_UI_FLAG_FULLSCREEN)
            }
            windowManager.addView(fullShieldView, fullShieldParams)

            updateOpacity(currentOpacity)
            return
        }

        // ==========================================
        // BRANCH 2: INTERACTIVE & RESIZABLE
        // ==========================================
        // GET TRUE EDGE-TO-EDGE SCREEN METRICS
        val realMetrics = android.util.DisplayMetrics()
        windowManager.defaultDisplay.getRealMetrics(realMetrics)
        val screenHeight = realMetrics.heightPixels
        val screenWidth = realMetrics.widthPixels

        val safeTopMargin = (resources.displayMetrics.density * 45).toInt()
        val safeBottomMargin = (resources.displayMetrics.density * 45).toInt()
        val handleHeight = (resources.displayMetrics.density * 40).toInt()

        val defaultHeight = if (savedShieldHeight != -1) savedShieldHeight else screenHeight / 2
        val defaultY = if (savedShieldY != -1) savedShieldY else screenHeight / 4
        val startY = defaultY.coerceIn(0, screenHeight - defaultHeight)

        fullShieldParams = WindowManager.LayoutParams(
            WindowManager.LayoutParams.MATCH_PARENT,
            defaultHeight,
            layoutType,
            WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE or
                    WindowManager.LayoutParams.FLAG_NOT_TOUCHABLE or
                    WindowManager.LayoutParams.FLAG_LAYOUT_IN_SCREEN or
                    WindowManager.LayoutParams.FLAG_LAYOUT_NO_LIMITS,
            PixelFormat.TRANSLUCENT
        ).apply {
            gravity = Gravity.TOP or Gravity.START
            x = 0
            y = startY
        }
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            fullShieldParams.layoutInDisplayCutoutMode = WindowManager.LayoutParams.LAYOUT_IN_DISPLAY_CUTOUT_MODE_SHORT_EDGES
        }

        fullShieldView = FrameLayout(this).apply {
            systemUiVisibility = (View.SYSTEM_UI_FLAG_IMMERSIVE_STICKY
                    or View.SYSTEM_UI_FLAG_LAYOUT_STABLE
                    or View.SYSTEM_UI_FLAG_LAYOUT_HIDE_NAVIGATION)
        }
        windowManager.addView(fullShieldView, fullShieldParams)

        topHandleParams = WindowManager.LayoutParams(
            WindowManager.LayoutParams.MATCH_PARENT,
            handleHeight,
            layoutType,
            WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE or
                    WindowManager.LayoutParams.FLAG_NOT_TOUCH_MODAL or
                    WindowManager.LayoutParams.FLAG_LAYOUT_IN_SCREEN or
                    WindowManager.LayoutParams.FLAG_LAYOUT_NO_LIMITS,
            PixelFormat.TRANSLUCENT
        ).apply {
            gravity = Gravity.TOP or Gravity.START
            x = 0
            y = maxOf(startY, safeTopMargin)
        }
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            topHandleParams.layoutInDisplayCutoutMode = WindowManager.LayoutParams.LAYOUT_IN_DISPLAY_CUTOUT_MODE_SHORT_EDGES
        }

        topHandleView = FrameLayout(this).apply {
            systemUiVisibility = (View.SYSTEM_UI_FLAG_IMMERSIVE_STICKY
                    or View.SYSTEM_UI_FLAG_LAYOUT_STABLE
                    or View.SYSTEM_UI_FLAG_LAYOUT_HIDE_NAVIGATION)

            val topPill = View(context).apply {
                layoutParams = FrameLayout.LayoutParams((resources.displayMetrics.density * 40).toInt(), (resources.displayMetrics.density * 5).toInt(), Gravity.CENTER)
                background = android.graphics.drawable.GradientDrawable().apply {
                    shape = android.graphics.drawable.GradientDrawable.RECTANGLE
                    cornerRadius = 20f
                    setColor(Color.parseColor("#80FFFFFF"))
                }
            }
            addView(topPill)
        }
        windowManager.addView(topHandleView, topHandleParams)

        val calcBottomY = startY + defaultHeight - handleHeight
        bottomHandleParams = WindowManager.LayoutParams(
            WindowManager.LayoutParams.MATCH_PARENT,
            handleHeight,
            layoutType,
            WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE or
                    WindowManager.LayoutParams.FLAG_NOT_TOUCH_MODAL or
                    WindowManager.LayoutParams.FLAG_LAYOUT_IN_SCREEN or
                    WindowManager.LayoutParams.FLAG_LAYOUT_NO_LIMITS,
            PixelFormat.TRANSLUCENT
        ).apply {
            gravity = Gravity.TOP or Gravity.START
            x = 0
            y = minOf(calcBottomY, screenHeight - safeBottomMargin - handleHeight)
        }
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            bottomHandleParams.layoutInDisplayCutoutMode = WindowManager.LayoutParams.LAYOUT_IN_DISPLAY_CUTOUT_MODE_SHORT_EDGES
        }

        bottomHandleView = FrameLayout(this).apply {
            systemUiVisibility = (View.SYSTEM_UI_FLAG_IMMERSIVE_STICKY
                    or View.SYSTEM_UI_FLAG_LAYOUT_STABLE
                    or View.SYSTEM_UI_FLAG_LAYOUT_HIDE_NAVIGATION)

            bottomPillView = View(context).apply {
                layoutParams = FrameLayout.LayoutParams((resources.displayMetrics.density * 40).toInt(), (resources.displayMetrics.density * 5).toInt(), Gravity.CENTER)
                background = android.graphics.drawable.GradientDrawable().apply {
                    shape = android.graphics.drawable.GradientDrawable.RECTANGLE
                    cornerRadius = 20f
                    setColor(Color.parseColor("#80FFFFFF"))
                }
            }
            addView(bottomPillView)
        }
        windowManager.addView(bottomHandleView, bottomHandleParams)

        topHandleView?.setOnTouchListener(object : View.OnTouchListener {
            private var initialY = 0
            private var initialTouchY = 0f
            override fun onTouch(v: View, event: MotionEvent): Boolean {
                when (event.action) {
                    MotionEvent.ACTION_DOWN -> {
                        initialY = fullShieldParams.y
                        initialTouchY = event.rawY
                        return true
                    }
                    MotionEvent.ACTION_MOVE -> {
                        val dy = (event.rawY - initialTouchY).toInt()
                        val newY = (initialY + dy).coerceIn(0, screenHeight - fullShieldParams.height)

                        fullShieldParams.y = newY

                        // CLAMP BOTH HANDLES
                        topHandleParams.y = maxOf(newY, safeTopMargin)
                        val calculatedBottomY = newY + fullShieldParams.height - handleHeight
                        bottomHandleParams.y = minOf(calculatedBottomY, screenHeight - safeBottomMargin - handleHeight)

                        windowManager.updateViewLayout(fullShieldView, fullShieldParams)
                        windowManager.updateViewLayout(topHandleView, topHandleParams)
                        windowManager.updateViewLayout(bottomHandleView, bottomHandleParams)
                        return true
                    }
                    MotionEvent.ACTION_UP -> {
                        savedShieldY = fullShieldParams.y
                        return true
                    }
                }
                return false
            }
        })

        bottomHandleView?.setOnTouchListener(object : View.OnTouchListener {
            private var initialHeight = 0
            private var initialTouchY = 0f
            private var initialTouchX = 0f
            private var initialOpacity = 0.85f

            override fun onTouch(v: View, event: MotionEvent): Boolean {
                when (event.action) {
                    MotionEvent.ACTION_DOWN -> {
                        initialHeight = fullShieldParams.height
                        initialTouchY = event.rawY
                        initialTouchX = event.rawX
                        initialOpacity = currentOpacity
                        return true
                    }
                    MotionEvent.ACTION_MOVE -> {
                        val dy = (event.rawY - initialTouchY).toInt()
                        val dx = event.rawX - initialTouchX

                        val newHeight = (initialHeight + dy).coerceIn(handleHeight * 2, screenHeight - fullShieldParams.y)
                        fullShieldParams.height = newHeight

                        // CLAMP BOTTOM HANDLE
                        val calculatedBottomY = fullShieldParams.y + newHeight - handleHeight
                        bottomHandleParams.y = minOf(calculatedBottomY, screenHeight - safeBottomMargin - handleHeight)

                        val opacityDelta = dx / screenWidth
                        val newOpacity = (initialOpacity + opacityDelta).coerceIn(0.15f, 0.95f)

                        updateOpacity(newOpacity)

                        windowManager.updateViewLayout(fullShieldView, fullShieldParams)
                        windowManager.updateViewLayout(bottomHandleView, bottomHandleParams)
                        return true
                    }
                    MotionEvent.ACTION_UP -> {
                        savedShieldHeight = fullShieldParams.height
                        val prefs = getSharedPreferences("ScreenShieldPrefs", Context.MODE_PRIVATE)
                        prefs.edit().putFloat("peep_ultra_opacity", currentOpacity).apply()
                        return true
                    }
                }
                return false
            }
        })

        updateOpacity(currentOpacity)
    }

    fun updateOpacity(opacity: Float) {
        currentOpacity = opacity
        if (fullShieldView != null) {
            val alphaInt = (opacity * 255 * darknessMultiplier).toInt().coerceIn(0, 255)
            fullShieldView?.setBackgroundColor(Color.argb(alphaInt, 0, 0, 0))

            bottomPillView?.let { pill ->
                val metrics = resources.displayMetrics
                val screenWidth = metrics.widthPixels
                val pillWidth = (metrics.density * 40).toInt()
                val availableWidth = screenWidth - pillWidth - (metrics.density * 32).toInt()

                val ratio = (opacity - 0.15f) / (0.95f - 0.15f)
                pill.translationX = (ratio * availableWidth) - (availableWidth / 2f)
            }
        }
    }

    fun hidePeepProtection() {
        try {
            fullShieldView?.let { if (it.isAttachedToWindow) windowManager.removeView(it) }
            topHandleView?.let { if (it.isAttachedToWindow) windowManager.removeView(it) }
            bottomHandleView?.let { if (it.isAttachedToWindow) windowManager.removeView(it) }
        } catch (e: Exception) {
            e.printStackTrace()
        }
        fullShieldView = null
        bottomPillView = null

        PeepTileService.updateTileState(this)
    }
}