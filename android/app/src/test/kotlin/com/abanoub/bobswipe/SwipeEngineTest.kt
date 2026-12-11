package com.abanoub.bobswipe

import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Test

class SwipeEngineTest {

    private fun engine() = SwipeEngine(
        longPressMs = 550L,
        doubleTapWindowMs = 320L,
        minPressGapMs = 90L,
    )

    @Test
    fun shortPressBecomesSwipeUp() {
        val e = engine()
        assertNull(e.onDown(0, 1000L))
        assertNull(e.onUp(1120L))
        assertEquals(1440L, e.nextDeadline())
        assertEquals(SwipeAction.SWIPE_UP, e.onTimer(1440L))
        assertNull(e.nextDeadline())
    }

    @Test
    fun doublePressBecomesCentreTapAndNoSwipe() {
        val e = engine()
        e.onDown(0, 1000L)
        assertNull(e.onUp(1100L))
        assertNull(e.onDown(0, 1250L))
        assertEquals(SwipeAction.TAP_CENTER, e.onUp(1350L))
        assertNull(e.nextDeadline())
    }

    @Test
    fun holdBecomesBackOnceAndRepeatsDoNothing() {
        val e = engine()
        assertNull(e.onDown(0, 0L))
        for (t in 100L..700L step 50L) {
            assertNull(e.onDown(1, t))
        }
        assertEquals(SwipeAction.BACK, e.onTimer(550L))
        assertNull(e.onTimer(600L))
        assertNull(e.onUp(700L))
        assertNull(e.nextDeadline())
    }

    @Test
    fun holdingTheSecondPressIsAlsoBack() {
        val e = engine()
        e.onDown(0, 0L)
        e.onUp(100L)
        assertNull(e.onDown(0, 200L))
        assertEquals(SwipeAction.BACK, e.onTimer(750L))
        assertNull(e.onUp(800L))
    }

    @Test
    fun longPressWithoutTimerStillDecidesOnRelease() {
        val e = engine()
        e.onDown(0, 0L)
        assertEquals(SwipeAction.BACK, e.onUp(600L))
    }

    @Test
    fun repeatNoiseRightAfterReleaseIsIgnored() {
        val e = engine()
        e.onDown(0, 0L)
        e.onUp(100L)
        assertEquals(SwipeAction.SWIPE_UP, e.onTimer(420L))
        assertNull(e.onDown(0, 150L))
        assertNull(e.onUp(250L))
        assertNull(e.nextDeadline())
    }

    @Test
    fun threeQuickPressesDoNotFireTwice() {
        val e = engine()
        e.onDown(0, 0L)
        e.onUp(60L)
        e.onDown(0, 140L)
        assertEquals(SwipeAction.TAP_CENTER, e.onUp(200L))
        assertNull(e.nextDeadline())
    }
}
