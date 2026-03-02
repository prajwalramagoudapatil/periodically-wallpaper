package com.example.periodically_wallpaper

import android.app.WallpaperManager
import android.content.Context
import androidx.work.*
import android.content.SharedPreferences
import java.io.File

import kotlin.random.Random

class WallpaperWorker(context: Context, params: WorkerParameters) : Worker(context, params) {
    override fun doWork(): Result {
        val appContext = applicationContext
        val prefs: SharedPreferences = appContext.getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)

        // Read Flutter-saved preferences
        val autoEnabled = prefs.getBoolean("flutter.autoEnabled", false)
        if (!autoEnabled) return Result.success()

        val pathSet = prefs.getStringSet("flutter.wallpaper_paths", null) ?: return Result.failure()
        val imagePaths = pathSet.toList().sorted() // Sorted to ensure consistent sequential order
        if (imagePaths.isEmpty()) return Result.failure()

        val randomOrder = prefs.getBoolean("flutter.randomOrder", true)
        val homeScreen = prefs.getBoolean("flutter.homeScreen", true)
        val lockScreen = prefs.getBoolean("flutter.lockScreen", false)

        return try {
            val selectedPath: String
            if (randomOrder) {
                selectedPath = imagePaths[Random.nextInt(imagePaths.size)]
            } else {
                // Sequential Logic: Get last index, increment, and save back
                val lastIndex = prefs.getInt("flutter.last_wallpaper_index", -1)
                val nextIndex = (lastIndex + 1) % imagePaths.size
                selectedPath = imagePaths[nextIndex]

                // Save the new index back to SharedPreferences
                prefs.edit().putInt("flutter.last_wallpaper_index", nextIndex).apply()
            }

            val file = File(selectedPath)
            if (file.exists()) {
                val wm = WallpaperManager.getInstance(appContext)
                val stream = file.inputStream()

                if (homeScreen && lockScreen) {
                    wm.setStream(stream)
                } else if (homeScreen) {
                    wm.setStream(stream, null, true, WallpaperManager.FLAG_SYSTEM)
                } else if (lockScreen) {
                    wm.setStream(stream, null, true, WallpaperManager.FLAG_LOCK)
                }
                Result.success()
            } else {
                Result.failure()
            }
        } catch (e: Exception) {
            Result.failure()
        }
    }
}