package com.abanoub.bobswipe

/** What a fingerprint interaction turns into. */
enum class SwipeAction { SWIPE_UP, TAP_CENTER, BACK }

/**
 * Turns the single key the fingerprint sensor sends (KEYCODE_F11 for every
 * touch) into short press / double press / long press.
 *
 * The sensor repeats the key while it is held, so repeats never start a press
 * and never emit anything: the long press is decided by the timer, which is
 * what [nextDeadline] is for.
 *
 * All timings are plain constructor parameters so they are easy to tune.
 *
 * The defaults are the ones the phone is tuned for:
 * - [longPressMs] 550: held that long is a back.
 * - [doubleTapWindowMs] 350: the second press has to land inside this, or the
 *   first press was a swipe. Long enough for a quick real double press.
 * - [minPressGapMs] 60: a down this close to the previous release is sensor
 *   noise, not a press. Kept small so a fast double press is never swallowed.
 */
class SwipeEngine(
    val longPressMs: Long = 550L,
    val doubleTapWindowMs: Long = 350L,
    val minPressGapMs: Long = 60L,
) {
    private enum class State { IDLE, PRESSING, WAITING_SECOND, LONG_DONE }

    private var state = State.IDLE
    private var downAt = 0L
    private var presses = 0
    private var longFired = false
    private var deadline = 0L
    private var lastUpAt = Long.MIN_VALUE / 4

    /** Feed a key down. Returns an action when this event decided one. */
    fun onDown(repeatCount: Int, eventTime: Long): SwipeAction? {
        if (repeatCount > 0) return null // held down: repeats are ignored

        when (state) {
            State.PRESSING -> return null // duplicate down for the same press
            State.WAITING_SECOND -> {
                presses = 2
                downAt = eventTime
                longFired = false
                state = State.PRESSING
                deadline = eventTime + longPressMs
                return null
            }
            State.IDLE -> {
                // A down this close to the previous release is repeat noise.
                if (eventTime - lastUpAt < minPressGapMs) return null
            }
            State.LONG_DONE -> Unit
        }

        presses = 1
        downAt = eventTime
        longFired = false
        state = State.PRESSING
        deadline = eventTime + longPressMs
        return null
    }

    /** Feed a key up. Returns an action when this event decided one. */
    fun onUp(eventTime: Long): SwipeAction? {
        when (state) {
            State.WAITING_SECOND -> return null // stray up
            State.LONG_DONE -> {
                state = State.IDLE
                presses = 0
                lastUpAt = eventTime
                return null
            }
            State.IDLE -> return null
            State.PRESSING -> Unit
        }

        val held = eventTime - downAt
        val wasSecondPress = presses >= 2
        lastUpAt = eventTime
        state = State.IDLE
        presses = 0

        if (held >= longPressMs) return SwipeAction.BACK
        if (wasSecondPress) return SwipeAction.TAP_CENTER

        state = State.WAITING_SECOND
        deadline = eventTime + doubleTapWindowMs
        return null
    }

    /** Called when [nextDeadline] is reached. */
    fun onTimer(eventTime: Long): SwipeAction? {
        return when (state) {
            State.PRESSING -> {
                if (longFired) {
                    null
                } else {
                    longFired = true
                    state = State.LONG_DONE
                    SwipeAction.BACK
                }
            }
            State.WAITING_SECOND -> {
                state = State.IDLE
                presses = 0
                SwipeAction.SWIPE_UP
            }
            else -> null
        }
    }

    /** When the pending timer must fire, or null when nothing is pending. */
    fun nextDeadline(): Long? = when (state) {
        State.PRESSING, State.WAITING_SECOND -> deadline
        else -> null
    }
}
