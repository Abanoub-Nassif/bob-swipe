package com.abanoub.bobswipe

import android.accessibilityservice.AccessibilityServiceInfo
import android.content.ComponentName
import android.content.Intent
import android.provider.Settings
import android.view.accessibility.AccessibilityManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {

    private var sink: EventChannel.EventSink? = null

    private val logListener: (List<SwipeLog.Entry>) -> Unit = { entries ->
        runOnUiThread { sink?.success(payload(entries)) }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val messenger = flutterEngine.dartExecutor.binaryMessenger

        MethodChannel(messenger, "bob_swipe/service").setMethodCallHandler { call, result ->
            when (call.method) {
                "isEnabled" -> result.success(isServiceEnabled())
                "openSettings" -> {
                    startActivity(
                        Intent(Settings.ACTION_ACCESSIBILITY_SETTINGS)
                            .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                    )
                    result.success(null)
                }
                "recent" -> result.success(payload(SwipeLog.snapshot()))
                else -> result.notImplemented()
            }
        }

        EventChannel(messenger, "bob_swipe/log").setStreamHandler(
            object : EventChannel.StreamHandler {
                override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                    sink = events
                    SwipeLog.addListener(logListener)
                    events?.success(payload(SwipeLog.snapshot()))
                }

                override fun onCancel(arguments: Any?) {
                    SwipeLog.removeListener(logListener)
                    sink = null
                }
            }
        )
    }

    private fun payload(entries: List<SwipeLog.Entry>): List<Map<String, Any>> =
        entries.map { mapOf("action" to it.action.name, "at" to it.at) }

    private fun isServiceEnabled(): Boolean {
        val expected = ComponentName(this, BobAccessibilityService::class.java)
        val manager = getSystemService(AccessibilityManager::class.java)
        if (manager != null && !manager.isEnabled) return false
        val enabled = Settings.Secure.getString(
            contentResolver,
            Settings.Secure.ENABLED_ACCESSIBILITY_SERVICES
        ) ?: return false
        return enabled.split(':')
            .mapNotNull { ComponentName.unflattenFromString(it) }
            .any { it == expected }
    }
}
