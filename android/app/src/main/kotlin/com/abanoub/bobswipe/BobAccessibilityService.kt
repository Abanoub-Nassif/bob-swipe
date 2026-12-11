package com.abanoub.bobswipe

import android.accessibilityservice.AccessibilityService
import android.accessibilityservice.AccessibilityServiceInfo
import android.accessibilityservice.GestureDescription
import android.graphics.Path
import android.os.Handler
import android.os.Looper
import android.os.SystemClock
import android.util.Log
import android.view.KeyEvent
import android.view.accessibility.AccessibilityEvent

/**
 * Reads the fingerprint sensor's key (KEYCODE_F11 on this phone, for every
 * touch: press, hold and swipe) and performs the mapped screen action.
 *
 * The key is never swallowed: onKeyEvent always returns false.
 */
class BobAccessibilityService : AccessibilityService() {

    private val engine = SwipeEngine()
    private val handler = Handler(Looper.getMainLooper())
    private var gestureInFlight = false

    private val timerRunnable = Runnable {
        val action = engine.onTimer(SystemClock.uptimeMillis())
        if (action != null) perform(action)
        scheduleTimer()
    }

    override fun onServiceConnected() {
        super.onServiceConnected()
        serviceInfo = (serviceInfo ?: AccessibilityServiceInfo()).apply {
            flags = flags or AccessibilityServiceInfo.FLAG_REQUEST_FILTER_KEY_EVENTS
            feedbackType = AccessibilityServiceInfo.FEEDBACK_GENERIC
            notificationTimeout = 100
        }
        SwipeLog.markConnected(true)
        Log.i(TAG, "service connected")
    }

    override fun onKeyEvent(event: KeyEvent): Boolean {
        if (event.keyCode != KeyEvent.KEYCODE_F11) return false

        val action = when (event.action) {
            KeyEvent.ACTION_DOWN -> engine.onDown(event.repeatCount, event.eventTime)
            KeyEvent.ACTION_UP -> engine.onUp(event.eventTime)
            else -> null
        }
        if (action != null) perform(action)
        scheduleTimer()
        return false // never swallow the key
    }

    private fun scheduleTimer() {
        handler.removeCallbacks(timerRunnable)
        val deadline = engine.nextDeadline() ?: return
        val delay = (deadline - SystemClock.uptimeMillis()).coerceAtLeast(1L)
        handler.postDelayed(timerRunnable, delay)
    }

    private fun perform(action: SwipeAction) {
        when (action) {
            SwipeAction.SWIPE_UP -> dispatchSwipeUp()
            SwipeAction.TAP_CENTER -> dispatchTapCenter()
            SwipeAction.BACK -> performGlobalAction(GLOBAL_ACTION_BACK)
        }
        SwipeLog.add(action)
        Log.i(TAG, "action $action")
    }

    private fun dispatchSwipeUp() {
        if (gestureInFlight) return
        val metrics = resources.displayMetrics
        val x = metrics.widthPixels / 2f
        val from = metrics.heightPixels * 0.68f
        val to = metrics.heightPixels * 0.36f
        val path = Path().apply {
            moveTo(x, from)
            lineTo(x, to)
        }
        dispatch(path, SWIPE_MS)
    }

    private fun dispatchTapCenter() {
        if (gestureInFlight) return
        val metrics = resources.displayMetrics
        val path = Path().apply {
            moveTo(metrics.widthPixels / 2f, metrics.heightPixels / 2f)
        }
        dispatch(path, TAP_MS)
    }

    private fun dispatch(path: Path, durationMs: Long) {
        val stroke = GestureDescription.StrokeDescription(path, 0L, durationMs)
        val gesture = GestureDescription.Builder().addStroke(stroke).build()
        gestureInFlight = true
        val dispatched = dispatchGesture(gesture, object : GestureResultCallback() {
            override fun onCompleted(gestureDescription: GestureDescription?) {
                gestureInFlight = false
            }

            override fun onCancelled(gestureDescription: GestureDescription?) {
                gestureInFlight = false
            }
        }, null)
        if (!dispatched) gestureInFlight = false
    }

    override fun onAccessibilityEvent(event: AccessibilityEvent?) = Unit

    override fun onInterrupt() = Unit

    override fun onDestroy() {
        handler.removeCallbacks(timerRunnable)
        SwipeLog.markConnected(false)
        super.onDestroy()
    }

    companion object {
        private const val TAG = "BobSwipe"
        private const val SWIPE_MS = 260L
        private const val TAP_MS = 60L
    }
}
