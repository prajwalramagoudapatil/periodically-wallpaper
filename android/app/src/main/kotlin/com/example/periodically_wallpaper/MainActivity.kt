package com.example.periodically_wallpaper

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import androidx.work.*
import java.util.concurrent.TimeUnit
import androidx.work.PeriodicWorkRequestBuilder


class MainActivity: FlutterActivity() {
    private val CHANNEL = "com.example.wallpaper/work"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL).setMethodCallHandler { call, result ->
            if (call.method == "startWallpaperWork") {
                val interval = call.argument<Double>("interval") ?: 1.0
                startWork(interval)
                result.success(true)
            } else {
                result.notImplemented()
            }
        }
    }

    private fun startWork(intervalHours: Double) {
        val intervalMins = (intervalHours * 60).toLong()
        val finalInterval = if (intervalMins < 15) 15L else intervalMins

        val workRequest = PeriodicWorkRequestBuilder<WallpaperWorker>(
            finalInterval, TimeUnit.MINUTES
        ).build()

        WorkManager.getInstance(this).enqueueUniquePeriodicWork(
            "WallpaperTask",
            ExistingPeriodicWorkPolicy.REPLACE,
            workRequest
        )
    }
}