// services/wallpaper_service.dart
import 'dart:io';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:wallpaper_manager_flutter/wallpaper_manager_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:path_provider/path_provider.dart';
import 'dart:async';
import 'package:workmanager/workmanager.dart';
import 'constants.dart';

class WallpaperService {
  static const String _prefsKey = 'wallpaper_paths';
  static const String _appFolderName = 'wallpaper_changer';
  static List<String> _imagePaths = [];
  // static Timer? _timer;
  static final WallpaperManagerFlutter _wallpaperPlugin = WallpaperManagerFlutter();

  // Load saved image paths from persistent storage
  static Future<void> loadSavedImages() async {
    final prefs = await SharedPreferences.getInstance();
    final paths = prefs.getStringList(_prefsKey) ?? [];
    _imagePaths = paths.where((path) => File(path).existsSync()).toList();
  }

  // Save image paths to persistent storage
  static Future<void> saveImagePaths(List<String> paths) async {
    _imagePaths = paths;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_prefsKey, paths);
  }

  // Get current settings
  static Future<WallpaperSettings> getSettings() async {
    final prefs = await SharedPreferences.getInstance();
    return WallpaperSettings(
      intervalHours: prefs.getDouble('interval') ?? 1.0,
      autoEnabled: prefs.getBool('autoEnabled') ?? false,
      homeScreen: prefs.getBool('homeScreen') ?? true,
      lockScreen: prefs.getBool('lockScreen') ?? false,
      randomOrder: prefs.getBool('randomOrder') ?? true,
      notifications: prefs.getBool('notifications') ?? true,
    );
  }

  // Change to next wallpaper
  static Future<bool> changeNextWallpaper() async {
    if (_imagePaths.isEmpty) return false;

    final settings = await getSettings();
    if (!settings.autoEnabled) return false;

    String nextImagePath;
    if (settings.randomOrder) {
      // Random selection
      final random = Random();
      nextImagePath = _imagePaths[random.nextInt(_imagePaths.length)];
    } else {
      // Sequential (cycle through list)
      final index = DateTime.now().millisecond % _imagePaths.length;
      nextImagePath = _imagePaths[index];
    }

    return await setWallpaper(nextImagePath, settings);
  }

  // Set specific wallpaper file
  static Future<bool> setWallpaper(String imagePath, WallpaperSettings settings) async {
    try {
      final file = File(imagePath);
      if (!await file.exists()) return false;

      List<int> locations = [];
      if (settings.homeScreen) locations.add(WallpaperManagerFlutter.homeScreen);
      if (settings.lockScreen) locations.add(WallpaperManagerFlutter.lockScreen);

      for (var location in locations) {
        await _wallpaperPlugin.setWallpaper(
          file,
          location,
        );
      }

      if (settings.notifications) {
        // Show notification (implement via flutter_local_notifications later)
        debugPrint('Wallpaper changed: $imagePath');
      }

      return true;
    } catch (e) {
      debugPrint('Wallpaper set failed: $e');
      return false;
    }
  }

  // Start auto-change timer
  static Future<void> startAutoChange() async {
    await loadSavedImages();
    final settings = await getSettings();

    await Workmanager().cancelAll();

    if (settings.autoEnabled && _imagePaths.isNotEmpty) {
      // 2. Calculate interval (Workmanager uses Duration)
      final int intervalMs = (settings.intervalHours * 60 * 60 * 1000).round();

      // 3. Register the OS-level task
      await Workmanager().registerPeriodicTask(
        "1", // Unique ID
        wallpaperTask,   // String key used in callbackDispatcher
        frequency: Duration(milliseconds: intervalMs < 900000 ? 900000 : intervalMs),
        existingWorkPolicy: ExistingPeriodicWorkPolicy.replace,
        inputData: {
          'intervalMs': intervalMs, // Optional: Pass data to the background
        },
        constraints: Constraints(
          networkType: NetworkType.notRequired,
        ),
      );

      debugPrint('Workmanager registered for every ${settings.intervalHours} hours');
    }

    // _timer?.cancel();
    // if (settings.autoEnabled && _imagePaths.isNotEmpty) {
    //   final intervalMs = (settings.intervalHours * 60 * 60 * 1000).round();
    //   _timer = Timer.periodic(Duration(milliseconds: intervalMs), (timer) async {
    //     await changeNextWallpaper();
    //   });
    // }
  }

  void startBackgroundWallpaperTimer(int intervalMs) {
    Workmanager().registerPeriodicTask(
      "1", // Unique ID
      wallpaperTask,
      frequency: Duration(milliseconds: intervalMs < 900000 ? 900000 : intervalMs),
      inputData: {
        'intervalMs': intervalMs,
      },
      existingWorkPolicy: ExistingPeriodicWorkPolicy.replace, // Replaces old timer if exists
      constraints: Constraints(
        networkType: NetworkType.notRequired,
        requiresBatteryNotLow: false,
      ),
    );
  }

  // Stop auto-change
  static Future<void> stopAutoChange() async {

    await Workmanager().cancelByUniqueName("wallpaper-task-unique-id");

    debugPrint("Background wallpaper service stopped.");

    // _timer?.cancel();
    // _timer = null;
  }

  // Get app's wallpaper folder
  static Future<String> getAppWallpaperFolder() async {
    final appDir = await getApplicationDocumentsDirectory();
    final folder = Directory('${appDir.path}/$_appFolderName');
    if (!await folder.exists()) {
      await folder.create(recursive: true);
    }
    return folder.path;
  }

  // Get all saved wallpapers
  static Future<List<File>> getSavedWallpapers() async {
    await loadSavedImages();
    return _imagePaths.map((path) => File(path)).where((f) => f.existsSync()).toList();
  }

  // Clear all saved wallpapers
  static Future<void> clearWallpapers() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_prefsKey);
    _imagePaths.clear();
  }

  // Check if service is ready
  static bool get isReady => _imagePaths.isNotEmpty;
  static int get wallpaperCount => _imagePaths.length;
}

class WallpaperSettings {
  final double intervalHours;
  final bool autoEnabled;
  final bool homeScreen;
  final bool lockScreen;
  final bool randomOrder;
  final bool notifications;

  WallpaperSettings({
    required this.intervalHours,
    required this.autoEnabled,
    required this.homeScreen,
    required this.lockScreen,
    required this.randomOrder,
    required this.notifications,
  });
}
