package com.CycleWheelMNG.CycleWheel

import android.content.Context
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "cyclewheel/widget")
            .setMethodCallHandler { call, result ->
                if (call.method == "update") {
                    val time = call.argument<String>("time") ?: "--:--"
                    val next = call.argument<String>("next") ?: ""
                    val glow = call.argument<Boolean>("glow") ?: false
                    getSharedPreferences(PREFS, Context.MODE_PRIVATE)
                        .edit()
                        .putString("time", time)
                        .putString("next", next)
                        .putBoolean("glow", glow)
                        .apply()
                    CycleWidgetProvider.refresh(this)
                    result.success(null)
                } else {
                    result.notImplemented()
                }
            }
    }

    companion object {
        const val PREFS = "cycle_widget"
    }
}
