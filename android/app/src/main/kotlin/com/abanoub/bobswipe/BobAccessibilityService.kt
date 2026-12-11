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

    /**
     * Gestures are queued instead of dropped. A tap that arrived while the
     * swipe before it was still running used to be thrown away, and a thrown
     * away tap is a link that never opens.
     */
    private val queue = ArrayDeque<GestureDescription>()
    private var gestureInFlight = false

    private val timerRunnable = Runnable {
        val action = engine.onTimer(SystemClock.uptimeMillis())
        if (action != null) perform(action)
        scheduleTimer()
    }

    /** A gesture that never reports back must not wedge the queue. */
    private val watchdogRunnable = Runnable {
        gestureInFlight = false
        pump()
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
            SwipeAction.SWIPE_UP -> enqueue(swipeUpGesture())
            SwipeAction.TAP_CENTER -> enqueue(doubleTapGesture())
            SwipeAction.BACK -> performGlobalAction(GLOBAL_ACTION_BACK)
        }
        SwipeLog.add(action)
        Log.i(TAG, "action $action")
    }

    /**
     * The finger travels from just above the bottom quarter (clear of the
     * system back/home gesture zone at the very bottom) up to near the top,
     * and it does it fast: a long quick fling is what turns the page, where a
     * short slow drag only nudges it.
     */
    private fun swipeUpGesture(): GestureDescription {
        val metrics = resources.displayMetrics
        val x = metrics.widthPixels / 2f
        val path = Path().apply {
            moveTo(x, metrics.heightPixels * SWIPE_FROM_Y)
            lineTo(x, metrics.heightPixels * SWIPE_TO_Y)
        }
        return GestureDescription.Builder()
            .addStroke(GestureDescription.StrokeDescription(path, 0L, SWIPE_MS))
            .build()
    }

    /**
     * Two taps at the centre of the screen, back to back in one gesture, so
     * the pair lands inside the double-tap window the app on screen waits
     * for. A single tap pauses a video; the pair is what registers a like.
     */
    private fun doubleTapGesture(): GestureDescription {
        val metrics = resources.displayMetrics
        val x = metrics.widthPixels / 2f
        val y = metrics.heightPixels * TAP_Y
        fun tapPath() = Path().apply { moveTo(x, y) }
        return GestureDescription.Builder()
            .addStroke(GestureDescription.StrokeDescription(tapPath(), 0L, TAP_MS))
            .addStroke(
                GestureDescription.StrokeDescription(tapPath(), TAP_MS + TAP_GAP_MS, TAP_MS)
            )
            .build()
    }

    private fun enqueue(gesture: GestureDescription) {
        if (queue.size >= MAX_QUEUE) return
        queue.addLast(gesture)
        pump()
    }

    private fun pump() {
        if (gestureInFlight) return
        val gesture = queue.removeFirstOrNull() ?: return
        gestureInFlight = true
        val dispatched = dispatchGesture(gesture, object : GestureResultCallback() {
            override fun onCompleted(gestureDescription: GestureDescription?) {
                finish()
            }

            override fun onCancelled(gestureDescription: GestureDescription?) {
                finish()
            }
        }, null)
        if (!dispatched) {
            gestureInFlight = false
            return
        }
        handler.postDelayed(watchdogRunnable, GESTURE_TIMEOUT_MS)
    }

    private fun finish() {
        handler.removeCallbacks(watchdogRunnable)
        gestureInFlight = false
        pump()
    }

    override fun onAccessibilityEvent(event: AccessibilityEvent?) = Unit

    override fun onInterrupt() = Unit

    override fun onDestroy() {
        handler.removeCallbacks(timerRunnable)
        handler.removeCallbacks(watchdogRunnable)
        queue.clear()
        SwipeLog.markConnected(false)
        super.onDestroy()
    }

    companion object {
        private const val TAG = "BobSwipe"

        /** Where the swipe starts: just above the bottom quarter of the screen. */
        private const val SWIPE_FROM_Y = 0.72f

        /** Where it ends: near the top. */
        private const val SWIPE_TO_Y = 0.10f

        /** Fast enough to be a fling, slow enough to stay a swipe and not a flick. */
        private const val SWIPE_MS = 130L

        /** Centre of the screen: where a like lives, and where a link usually is. */
        private const val TAP_Y = 0.5f

        /** One tap down-to-up. Too short and some apps drop it as a stray touch. */
        private const val TAP_MS = 55L

        /** Gap between the two taps of the double tap. */
        private const val TAP_GAP_MS = 55L

        private const val MAX_QUEUE = 3
        private const val GESTURE_TIMEOUT_MS = 1500L
    }
}
