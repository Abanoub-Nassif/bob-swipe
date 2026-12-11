package com.abanoub.bobswipe

import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Test

class SwipeEngineTest {

    private fun engine() = SwipeEngine()

    @Test
    fun shortPressBecomesSwipeUp() {
        val e = engine()
        assertNull(e.onDown(0, 1000L))
        assertNull(e.onUp(1120L))
        assertEquals(1470L, e.nextDeadline())
        assertEquals(SwipeAction.SWIPE_UP, e.onTimer(1470L))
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
    fun fastDoublePressIsNotSwallowed() {
        // 70 ms between the release and the next press: a quick double press.
        val e = engine()
        e.onDown(0, 1000L)
        assertNull(e.onUp(1060L))
        assertNull(e.onDown(0, 1130L))
        assertEquals(SwipeAction.TAP_CENTER, e.onUp(1190L))
        assertNull(e.nextDeadline())
    }

    @Test
    fun pressAfterTheWindowIsANewPressNotADouble() {
        val e = engine()
        e.onDown(0, 1000L)
        assertNull(e.onUp(1100L))
        assertEquals(SwipeAction.SWIPE_UP, e.onTimer(1450L)) // 1100 + 350
        assertNull(e.onDown(0, 1600L)) // a fresh press, long after the release
        assertNull(e.onUp(1700L))
        assertEquals(2050L, e.nextDeadline())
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
        assertEquals(SwipeAction.SWIPE_UP, e.onTimer(450L))
        assertNull(e.onDown(0, 120L)) // 20 ms after the release: ignored
        assertNull(e.onUp(200L))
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
