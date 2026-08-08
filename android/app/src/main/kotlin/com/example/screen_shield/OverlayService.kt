package com.example.screen_shield

import android.annotation.SuppressLint
import android.app.Service
import android.content.Context
import android.content.Intent
import android.graphics.Color
import android.graphics.PixelFormat
import android.os.Build
import android.os.IBinder
import android.os.PowerManager
import android.view.Gravity
import android.view.LayoutInflater
import android.view.MotionEvent
import android.view.View
import android.view.WindowManager
import android.widget.FrameLayout
import android.widget.ImageView
import kotlin.math.hypot

class OverlayService : Service() {

    private lateinit var windowManager: WindowManager
    private var bubbleView: View? = null
    private var trashView: View? = null

    // --- 3-Window Architecture Views ---
    private var fullShieldView: View? = null
    private var topHandleView: View? = null
    private var bottomHandleView: View? = null

    private var bottomPillView: View? = null

    private lateinit var bubbleParams: WindowManager.LayoutParams
    private lateinit var trashParams: WindowManager.LayoutParams

    // --- 3-Window Architecture Params ---
    private lateinit var fullShieldParams: WindowManager.LayoutParams
    private lateinit var topHandleParams: WindowManager.LayoutParams
    private lateinit var bottomHandleParams: WindowManager.LayoutParams

    private var wakeLock: PowerManager.WakeLock? = null
    var currentMode = "MODE_NONE"
    private var isExpanded = false
    private var currentOpacity = 0.85f
    private var currentScreenTech = "oled"

    private lateinit var sensorManager: android.hardware.SensorManager
    private var proximitySensor: android.hardware.Sensor? = null
    private var isExpandedBySensor = false
    private var screenOffReceiver: android.content.BroadcastReceiver? = null

    private var lastTapTime = 0L
    private var savedBubbleX = 0
    private var savedBubbleY = 0
    private var savedShieldY = -1
    private var savedShieldHeight = -1

    companion object {
        @SuppressLint("StaticFieldLeak")
        var instance: OverlayService? = null
        var onOverlayDestroyedListener: (() -> Unit)? = null
    }

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onCreate() {
        super.onCreate()
        instance = this
        windowManager = getSystemService(Context.WINDOW_SERVICE) as WindowManager

        val powerManager = getSystemService(Context.POWER_SERVICE) as PowerManager
        wakeLock = powerManager.newWakeLock(
            PowerManager.SCREEN_BRIGHT_WAKE_LOCK or PowerManager.ACQUIRE_CAUSES_WAKEUP,
            "ScreenShield::NativeWakeLock"
        ).apply {
            setReferenceCounted(false)
        }

        sensorManager = getSystemService(Context.SENSOR_SERVICE) as android.hardware.SensorManager
        proximitySensor = sensorManager.getDefaultSensor(android.hardware.Sensor.TYPE_PROXIMITY)

        screenOffReceiver = object : android.content.BroadcastReceiver() {
            override fun onReceive(context: Context?, intent: Intent?) {
                if (intent?.action == Intent.ACTION_SCREEN_OFF) {
                    if (isExpanded) {
                        toggleBlackShield()
                    }
                }
            }
        }
        val filter = android.content.IntentFilter(Intent.ACTION_SCREEN_OFF)
        registerReceiver(screenOffReceiver, filter)
    }

    private val proximityListener = object : android.hardware.SensorEventListener {
        override fun onSensorChanged(event: android.hardware.SensorEvent?) {
            if (event?.sensor?.type == android.hardware.Sensor.TYPE_PROXIMITY && currentMode == "MODE_VIDEO") {
                val distance = event.values[0]
                val isNear = distance < (proximitySensor?.maximumRange ?: 5f) && distance < 5f

                if (isNear) {
                    if (!isExpanded) {
                        isExpandedBySensor = true
                        toggleBlackShield()
                    }
                } else {
                    if (isExpanded && isExpandedBySensor) {
                        toggleBlackShield()
                    }
                }
            }
        }
        override fun onAccuracyChanged(sensor: android.hardware.Sensor?, accuracy: Int) {}
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        val mode = intent?.getStringExtra("MODE") ?: "MODE_VIDEO"
        val opacity = intent?.getFloatExtra("OPACITY", 0.85f) ?: 0.85f
        val forceWakeLock = intent?.getBooleanExtra("FORCE_WAKELOCK", false) ?: false
        val screenTech = intent?.getStringExtra("SCREEN_TECH") ?: "oled"
        val isInteractive = intent?.getBooleanExtra("IS_INTERACTIVE", false) ?: false

        currentMode = mode
        currentOpacity = opacity
        currentScreenTech = screenTech

        if (mode == "MODE_PEEP") {
            showPeepProtection(opacity, isInteractive)
            sensorManager.unregisterListener(proximityListener)
        } else {
            showBubble()
            if (forceWakeLock) acquireWakeLock() else releaseWakeLock()

            proximitySensor?.let {
                sensorManager.registerListener(proximityListener, it, android.hardware.SensorManager.SENSOR_DELAY_NORMAL)
            }
        }

        return START_NOT_STICKY
    }

    @SuppressLint("ClickableViewAccessibility")
    private fun showPeepProtection(opacity: Float, isInteractive: Boolean) {
        removeViews()

        val layoutType = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            WindowManager.LayoutParams.TYPE_APPLICATION_OVERLAY
        } else {
            @Suppress("DEPRECATION")
            WindowManager.LayoutParams.TYPE_PHONE
        }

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
                fullShieldParams.layoutInDisplayCutoutMode =
                    WindowManager.LayoutParams.LAYOUT_IN_DISPLAY_CUTOUT_MODE_SHORT_EDGES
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

        val safeTopMargin = dpToPx(45)
        val safeBottomMargin = dpToPx(45)
        val handleHeight = dpToPx(40)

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
                layoutParams = FrameLayout.LayoutParams(dpToPx(40), dpToPx(5), Gravity.CENTER)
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
                layoutParams = FrameLayout.LayoutParams(dpToPx(40), dpToPx(5), Gravity.CENTER)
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

                        val newHeight = (initialHeight + dy).coerceIn(dpToPx(100), screenHeight - fullShieldParams.y)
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
                        prefs.edit().putFloat("peep_standard_opacity", currentOpacity).apply()
                        return true
                    }
                }
                return false
            }
        })

        updateOpacity(currentOpacity)
    }

    @SuppressLint("ClickableViewAccessibility")
    private fun showBubble() {
        removeViews()

        val layoutType = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            WindowManager.LayoutParams.TYPE_APPLICATION_OVERLAY
        } else {
            @Suppress("DEPRECATION")
            WindowManager.LayoutParams.TYPE_PHONE
        }

        val inflater = LayoutInflater.from(this)
        bubbleView = inflater.inflate(R.layout.bubble_layout, null)
        trashView = inflater.inflate(R.layout.trash_layout, null)

        val sizePx = dpToPx(60)

        bubbleParams = WindowManager.LayoutParams(
            sizePx,
            sizePx,
            layoutType,
            WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE,
            PixelFormat.TRANSLUCENT
        ).apply {
            gravity = Gravity.TOP or Gravity.END
            x = dpToPx(16)
            y = dpToPx(200)
        }

        val trashWindowSizePx = dpToPx(120)

        trashParams = WindowManager.LayoutParams(
            trashWindowSizePx,
            trashWindowSizePx,
            layoutType,
            WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE,
            PixelFormat.TRANSLUCENT
        ).apply {
            gravity = Gravity.BOTTOM or Gravity.CENTER_HORIZONTAL
            y = dpToPx(50)
        }

        windowManager.addView(bubbleView, bubbleParams)
        setupDragPhysics()
    }

    @SuppressLint("ClickableViewAccessibility")
    private fun setupDragPhysics() {
        val bubble = bubbleView ?: return

        bubble.setOnTouchListener(object : View.OnTouchListener {
            private var initialX = 0
            private var initialY = 0
            private var initialTouchX = 0f
            private var initialTouchY = 0f
            private var isDragging = false
            private var touchDownTime = 0L

            override fun onTouch(v: View, event: MotionEvent): Boolean {
                when (event.action) {
                    MotionEvent.ACTION_DOWN -> {
                        initialX = bubbleParams.x
                        initialY = bubbleParams.y
                        initialTouchX = event.rawX
                        initialTouchY = event.rawY
                        isDragging = false
                        touchDownTime = System.currentTimeMillis()
                        return true
                    }

                    MotionEvent.ACTION_MOVE -> {
                        if (isExpanded) return true

                        val dx = (event.rawX - initialTouchX).toInt()
                        val dy = (event.rawY - initialTouchY).toInt()

                        if (hypot(dx.toDouble(), dy.toDouble()) > 10) {
                            isDragging = true
                            if (trashView?.parent == null) {
                                windowManager.addView(trashView, trashParams)
                            }
                        }

                        if (isDragging) {
                            bubbleParams.x = initialX - dx
                            bubbleParams.y = initialY + dy
                            windowManager.updateViewLayout(bubbleView, bubbleParams)

                            checkTrashIntersection()
                        }
                        return true
                    }

                    MotionEvent.ACTION_UP -> {
                        if (isDragging && !isExpanded) {
                            val isOverTrash = checkTrashIntersection()
                            if (trashView?.parent != null) {
                                windowManager.removeView(trashView)
                            }

                            if (isOverTrash) {
                                stopSelf()
                                return true
                            }
                        } else {
                            val clickDuration = System.currentTimeMillis() - touchDownTime
                            if (clickDuration < 300) {
                                v.performClick()
                                if (!isExpanded) {
                                    toggleBlackShield()
                                } else {
                                    val currentTime = System.currentTimeMillis()
                                    if (currentTime - lastTapTime < 400) {
                                        toggleBlackShield()
                                        lastTapTime = 0L
                                    } else {
                                        lastTapTime = currentTime
                                    }
                                }
                            }
                        }
                        return true
                    }
                }
                return false
            }
        })
    }

    private fun toggleBlackShield() {
        val bg = bubbleView?.findViewById<View>(R.id.bubble_bg)
        val icon = bubbleView?.findViewById<ImageView>(R.id.bubble_icon)

        if (!isExpanded) {
            savedBubbleX = bubbleParams.x
            savedBubbleY = bubbleParams.y

            bubbleParams.width = WindowManager.LayoutParams.MATCH_PARENT
            bubbleParams.height = WindowManager.LayoutParams.MATCH_PARENT
            bubbleParams.gravity = Gravity.TOP or Gravity.START
            bubbleParams.x = 0
            bubbleParams.y = 0

            bubbleParams.flags = bubbleParams.flags or
                    WindowManager.LayoutParams.FLAG_LAYOUT_IN_SCREEN or
                    WindowManager.LayoutParams.FLAG_LAYOUT_NO_LIMITS or
                    WindowManager.LayoutParams.FLAG_FULLSCREEN

            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
                bubbleParams.layoutInDisplayCutoutMode =
                    WindowManager.LayoutParams.LAYOUT_IN_DISPLAY_CUTOUT_MODE_SHORT_EDGES
            }

            if (currentMode == "MODE_VIDEO" && currentScreenTech == "lcd") {
                bubbleParams.screenBrightness = 0.0f
            } else {
                bubbleParams.screenBrightness = WindowManager.LayoutParams.BRIGHTNESS_OVERRIDE_NONE
            }

            bubbleView?.apply {
                systemUiVisibility = (View.SYSTEM_UI_FLAG_IMMERSIVE_STICKY
                        or View.SYSTEM_UI_FLAG_LAYOUT_STABLE
                        or View.SYSTEM_UI_FLAG_LAYOUT_HIDE_NAVIGATION
                        or View.SYSTEM_UI_FLAG_LAYOUT_FULLSCREEN
                        or View.SYSTEM_UI_FLAG_HIDE_NAVIGATION
                        or View.SYSTEM_UI_FLAG_FULLSCREEN)
                setBackgroundColor(Color.BLACK)
            }

            bg?.visibility = View.GONE
            icon?.visibility = View.GONE

            windowManager.updateViewLayout(bubbleView, bubbleParams)
            isExpanded = true
        } else {
            val sizePx = dpToPx(60)
            bubbleParams.width = sizePx
            bubbleParams.height = sizePx
            bubbleParams.gravity = Gravity.TOP or Gravity.END
            bubbleParams.x = savedBubbleX
            bubbleParams.y = savedBubbleY

            bubbleParams.flags = bubbleParams.flags and
                    (WindowManager.LayoutParams.FLAG_LAYOUT_IN_SCREEN or
                            WindowManager.LayoutParams.FLAG_LAYOUT_NO_LIMITS or
                            WindowManager.LayoutParams.FLAG_FULLSCREEN).inv()

            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
                bubbleParams.layoutInDisplayCutoutMode =
                    WindowManager.LayoutParams.LAYOUT_IN_DISPLAY_CUTOUT_MODE_DEFAULT
            }

            bubbleParams.screenBrightness = WindowManager.LayoutParams.BRIGHTNESS_OVERRIDE_NONE

            bubbleView?.apply {
                systemUiVisibility = View.SYSTEM_UI_FLAG_VISIBLE
                setBackgroundColor(Color.TRANSPARENT)
            }

            bg?.visibility = View.VISIBLE
            icon?.visibility = View.VISIBLE

            windowManager.updateViewLayout(bubbleView, bubbleParams)
            isExpanded = false
            isExpandedBySensor = false
        }
    }

    private fun checkTrashIntersection(): Boolean {
        val bubble = bubbleView ?: return false
        val trash = trashView ?: return false

        val bubbleLocation = IntArray(2)
        val trashLocation = IntArray(2)

        bubble.getLocationOnScreen(bubbleLocation)
        trash.getLocationOnScreen(trashLocation)

        val bubbleCenterX = bubbleLocation[0] + bubble.width / 2
        val bubbleCenterY = bubbleLocation[1] + bubble.height / 2

        val trashCenterX = trashLocation[0] + trash.width / 2
        val trashCenterY = trashLocation[1] + trash.height / 2

        val distance = hypot(
            (bubbleCenterX - trashCenterX).toDouble(),
            (bubbleCenterY - trashCenterY).toDouble()
        )

        val isOver = distance < 200

        trash.findViewById<View>(R.id.trash_background)?.setBackgroundResource(
            if (isOver) R.drawable.bg_amber_circle else R.drawable.bg_trash_circle
        )
        trash.findViewById<ImageView>(R.id.trash_icon)?.setColorFilter(
            if (isOver) Color.RED else Color.WHITE
        )
        trash.findViewById<View>(R.id.trash_container)?.apply {
            scaleX = if (isOver) 1.25f else 1.0f
            scaleY = if (isOver) 1.25f else 1.0f
        }

        return isOver
    }

    fun updateOpacity(opacity: Float) {
        currentOpacity = opacity
        if (currentMode == "MODE_PEEP" && fullShieldView != null) {
            val alphaInt = (opacity * 255).toInt().coerceIn(0, 255)
            fullShieldView?.setBackgroundColor(Color.argb(alphaInt, 0, 0, 0))

            bottomPillView?.let { pill ->
                val metrics = resources.displayMetrics
                val screenWidth = metrics.widthPixels
                val pillWidth = dpToPx(40)
                val availableWidth = screenWidth - pillWidth - dpToPx(32)

                val ratio = (opacity - 0.15f) / (0.95f - 0.15f)
                pill.translationX = (ratio * availableWidth) - (availableWidth / 2f)
            }
        }
    }

    fun acquireWakeLock() {
        wakeLock?.let { if (!it.isHeld) it.acquire(10 * 60 * 1000L) }
    }

    fun releaseWakeLock() {
        wakeLock?.let { if (it.isHeld) it.release() }
    }

    private fun removeViews() {
        try {
            bubbleView?.let { if (it.isAttachedToWindow) windowManager.removeView(it) }
            trashView?.let { if (it.isAttachedToWindow) windowManager.removeView(it) }

            fullShieldView?.let { if (it.isAttachedToWindow) windowManager.removeView(it) }
            topHandleView?.let { if (it.isAttachedToWindow) windowManager.removeView(it) }
            bottomHandleView?.let { if (it.isAttachedToWindow) windowManager.removeView(it) }
        } catch (e: Exception) {
            e.printStackTrace()
        }
        bottomPillView = null
    }

    private fun dpToPx(dp: Int): Int {
        return (applicationContext.resources.displayMetrics.density * dp).toInt()
    }

    override fun onDestroy() {
        super.onDestroy()
        releaseWakeLock()
        removeViews()

        sensorManager.unregisterListener(proximityListener)
        screenOffReceiver?.let { unregisterReceiver(it) }

        instance = null
        onOverlayDestroyedListener?.invoke()

        PeepTileService.updateTileState(this)
        VideoSaverTileService.updateTileState(this)
    }
}