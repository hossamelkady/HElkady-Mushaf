package com.helkady.mushaf

import android.content.Intent
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private var channel: MethodChannel? = null
    private var pending: String? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        channel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "ayat/app")
        channel?.setMethodCallHandler { call, result ->
            if (call.method == "pending") {
                result.success(pending)
                pending = null
            } else {
                result.notImplemented()
            }
        }
        handleIntent(intent)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        handleIntent(intent)
    }

    /// A tap on the home-screen widget carries the ayah to open.
    private fun handleIntent(intent: Intent?) {
        val open = intent?.getStringExtra("ayat_open") ?: return
        intent.removeExtra("ayat_open")
        val ch = channel
        if (ch != null) ch.invokeMethod("open", open) else pending = open
    }
}
