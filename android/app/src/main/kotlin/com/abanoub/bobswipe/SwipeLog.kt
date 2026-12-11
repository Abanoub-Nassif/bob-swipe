package com.abanoub.bobswipe

import java.util.concurrent.CopyOnWriteArraySet

/** The last few actions, so the app can show what the sensor was read as. */
object SwipeLog {
    data class Entry(val action: SwipeAction, val at: Long)

    private const val MAX = 8
    private val entries = ArrayDeque<Entry>()
    private val listeners = CopyOnWriteArraySet<(List<Entry>) -> Unit>()

    @Volatile
    var serviceConnected: Boolean = false
        private set

    fun add(action: SwipeAction) {
        synchronized(entries) {
            entries.addFirst(Entry(action, System.currentTimeMillis()))
            while (entries.size > MAX) entries.removeLast()
        }
        notifyListeners()
    }

    fun markConnected(connected: Boolean) {
        serviceConnected = connected
        notifyListeners()
    }

    fun snapshot(): List<Entry> = synchronized(entries) { entries.toList() }

    fun addListener(listener: (List<Entry>) -> Unit) {
        listeners.add(listener)
    }

    fun removeListener(listener: (List<Entry>) -> Unit) {
        listeners.remove(listener)
    }

    private fun notifyListeners() {
        val copy = snapshot()
        listeners.forEach { it(copy) }
    }
}
