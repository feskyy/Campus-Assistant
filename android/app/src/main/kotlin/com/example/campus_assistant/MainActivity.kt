package com.example.campus_assistant

import android.content.pm.PackageManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "campus/maps")
            .setMethodCallHandler { call, result ->
                if (call.method != "hasApiKey") {
                    result.notImplemented()
                } else {
                    @Suppress("DEPRECATION")
                    val info = packageManager.getApplicationInfo(packageName, PackageManager.GET_META_DATA)
                    val apiKey = info.metaData?.getString("com.google.android.geo.API_KEY")
                    result.success(!apiKey.isNullOrBlank())
                }
            }
    }
}
