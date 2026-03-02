import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:async';
import 'package:periodically_wallpaper/services/wallpaper_service.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  SettingsScreenState createState() => SettingsScreenState();
}

class SettingsScreenState extends State<SettingsScreen> {
  double _changeIntervalHours = 1.0;  // 15min-24hrs
  bool _isAutoChangeEnabled = false;
  bool _setHomeScreen = true;
  bool _setLockScreen = false;
  bool _randomOrder = true;
  bool _showNotifications = true;
  Timer? _timer;
  static const double _minInterval = 0.25;  // 15min
  static const double _maxInterval = 24.0;
  static const platform = MethodChannel('com.example.wallpaper/work');

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _changeIntervalHours = prefs.getDouble('interval') ?? 1.0;
      _isAutoChangeEnabled = prefs.getBool('autoEnabled') ?? false;
      _setHomeScreen = prefs.getBool('homeScreen') ?? true;
      _setLockScreen = prefs.getBool('lockScreen') ?? false;
      _randomOrder = prefs.getBool('randomOrder') ?? true;
      _showNotifications = prefs.getBool('notifications') ?? true;
    });
  }


  Future<void> _updateNativeTimer() async {
    try {
      await platform.invokeMethod('startWallpaperWork', {
        'interval': _changeIntervalHours,
      });
    } on Exception catch (e) {
      print("Failed to start native work: ${e.toString()}");
    }
  }

  String _formatDuration() {
    final mins = (_changeIntervalHours * 60).round();
    return mins == 1 ? '1 minute' : '$mins minutes';
  }

  void _updateTimer() {

    WallpaperService.startAutoChange();
  }

  Future<void> _saveSettings() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble('interval', _changeIntervalHours);
    await prefs.setBool('autoEnabled', _isAutoChangeEnabled);
    await prefs.setBool('homeScreen', _setHomeScreen);
    await prefs.setBool('lockScreen', _setLockScreen);
    await prefs.setBool('randomOrder', _randomOrder);
    await prefs.setBool('notifications', _showNotifications);

    _updateTimer();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Settings saved! Next change in ${_formatDuration()}')),
    );
  }


  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Wallpaper Settings'),
      ),
      body: ListView(
        padding: EdgeInsets.all(16),
        children: [

          // Interval Slider
          Card(
            child: ListTile(
              title: Text('Change Interval'),
              subtitle: Text('${_formatDuration()}'),
              // trailing: Text('${_changeIntervalHours.toStringAsFixed(1)}h'),
              trailing: Text('Tap to change interval'),
              onTap: () => _showIntervalDialog(),
            ),
          ),

          // Auto Change Toggle
          SwitchListTile(
            title: Text('Auto Change Wallpapers'),
            subtitle: Text('Changes automatically per interval'),
            value: _isAutoChangeEnabled,
            onChanged: (val) => setState(() => _isAutoChangeEnabled = val),
          ),
          // Screen Selection
          Card(
            child: Column(
              children: [
                SwitchListTile(
                  title: Text('Home Screen'),
                  value: _setHomeScreen,
                  onChanged: (val) => setState(() => _setHomeScreen = val),
                ),
                SwitchListTile(
                  title: Text('Lock Screen'),
                  value: _setLockScreen,
                  onChanged: (val) => setState(() => _setLockScreen = val),
                ),
              ],
            ),
          ),

          // Order
          SwitchListTile(
            title: Text('Random Order'),
            subtitle: Text('Cycle randomly instead of sequentially'),
            value: _randomOrder,
            onChanged: (val) => setState(() => _randomOrder = val),
          ),

          // Notifications
          SwitchListTile(
            title: Text('Change Notifications'),
            subtitle: Text('Show toast when wallpaper changes'),
            value: _showNotifications,
            onChanged: (val) => setState(() => _showNotifications = val),
          ),

          // Divider
          Divider(height: 32),

          // Status
          Card(
            color: _isAutoChangeEnabled ? Colors.green.shade50 : Colors.grey.shade100,
            child: ListTile(
              title: Text(_isAutoChangeEnabled ? 'Auto-Change ON' : 'Auto-Change OFF'),
              subtitle: Text(_isAutoChangeEnabled
                  ? 'Next change: ${_formatDuration()}'
                  : 'Enable to start auto-changing'),
              trailing: _isAutoChangeEnabled
                  ? Icon(Icons.auto_awesome, color: Colors.green)
                  : Icon(Icons.auto_awesome_outlined, color: Colors.grey),
            ),
          ),
        ],
      ),
      floatingActionButton: ElevatedButton(
          onPressed: _saveSettings,
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.green,
            foregroundColor: Colors.white,
            minimumSize: Size(120, 50),
          ),
          child: Text('Save')
      ),
    );
  }

  void _showIntervalDialog() {
    int selectedHours = _changeIntervalHours.floor();
    int selectedMinutes = ((_changeIntervalHours - selectedHours) * 60).round();
    if (selectedMinutes == 60) {
      selectedMinutes = 0;
      selectedHours += 1;
    }

    final int minHours = _minInterval.floor();
    final int maxHours = _maxInterval.floor();

    FixedExtentScrollController minuteController = FixedExtentScrollController(
      initialItem: selectedMinutes,
    );

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text('Select Interval'),
          content: SizedBox(
            height: 200,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Hours picker
                Expanded(
                  child: CupertinoPicker(
                    scrollController: FixedExtentScrollController(
                      initialItem: selectedHours - minHours,
                    ),
                    itemExtent: 40,
                    onSelectedItemChanged: (index) {
                      setDialogState(() {
                        selectedHours = minHours + index;

                        // If 0h selected and current minutes is 0, force to 1
                        if (selectedHours == 0 && selectedMinutes <= 15) {
                          selectedMinutes = 1;
                          minuteController.jumpToItem(1);
                        }

                        _changeIntervalHours = selectedHours + selectedMinutes / 60.0;
                      });
                    },
                    children: [
                      for (int h = minHours; h <= maxHours; h++)
                        Center(child: Text('$h h', style: TextStyle(fontSize: 20))),
                    ],
                  ),
                ),

                // Minutes picker (0–59)
                Expanded(
                  child: CupertinoPicker(
                    scrollController: minuteController,
                    itemExtent: 40,
                    onSelectedItemChanged: (index) {
                      setDialogState(() {
                        // Prevent 0h 0min
                        if (selectedHours == 0 && index <= 15) {
                          selectedMinutes = 16;
                          minuteController.jumpToItem(16);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('Min 16 min')),
                          );
                        } else {
                          selectedMinutes = index;
                        }

                        _changeIntervalHours = selectedHours + selectedMinutes / 60.0;
                      });
                    },
                    children: [
                      for (int m = 0; m < 60; m++)
                        Center(child: Text('$m min', style: TextStyle(fontSize: 20))),
                    ],
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text('Cancel'),
            ),
            TextButton(
              onPressed: () {
                setState(() {
                  _changeIntervalHours = selectedHours + selectedMinutes / 60.0;
                });
                Navigator.pop(context);
              },
              child: Text('Done'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}
