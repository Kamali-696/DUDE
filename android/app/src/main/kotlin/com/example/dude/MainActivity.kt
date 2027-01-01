package com.example.dude

import android.appwidget.AppWidgetManager
import android.content.ComponentName
import android.content.Intent
import android.os.Build
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.util.TimeZone

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        // The Dart side is lib/core/platform/dude_platform.dart.
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "dude/platform")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "timeZone" -> result.success(TimeZone.getDefault().id)
                    "updateWidget" -> {
                        DudeWidget.save(this, call.arguments as String)
                        result.success(null)
                    }
                    "pinWidget" -> result.success(pinWidget())
                    "takeRoute" -> result.success(takeRoute())
                    else -> result.notImplemented()
                }
            }
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
    }

    private fun takeRoute(): String? {
        val route = intent?.getStringExtra(DudeWidget.EXTRA_ROUTE)
        intent?.removeExtra(DudeWidget.EXTRA_ROUTE)
        return route
    }

    private fun pinWidget(): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return false
        val manager = getSystemService(AppWidgetManager::class.java) ?: return false
        return manager.isRequestPinAppWidgetSupported &&
            manager.requestPinAppWidget(ComponentName(this, DudeWidget::class.java), null, null)
    }
}
