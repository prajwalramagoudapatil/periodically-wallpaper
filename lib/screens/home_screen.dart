import 'dart:io';

import 'package:flutter/material.dart';
import '../services/wallpaper_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  HomeScreenState createState() => HomeScreenState();
}

class HomeScreenState extends State<HomeScreen> {
  int _wallpaperCount = 0;
  bool _autoEnabled = false;
  String _nextChange = 'Never';
  List<String> _previewPaths = [];
  static const String _nextChangeTimeKey = 'next_change_time_ms';


  @override
  void initState() {
    super.initState();
    _loadStatus();
  }

  Future<void> _loadStatus() async {
    await WallpaperService.loadSavedImages();
    final settings = await WallpaperService.getSettings();
    final prefs = await SharedPreferences.getInstance();
    final savedMs = prefs.getInt(_nextChangeTimeKey) ?? 0;
    final nextTime = DateTime.fromMillisecondsSinceEpoch(savedMs);


    final wallpapers = await WallpaperService.getSavedWallpapers();
    setState(() {
      _wallpaperCount = wallpapers.length;
      _autoEnabled = settings.autoEnabled;
      _previewPaths = wallpapers.take(5).map((f) => f.path).toList();
      _nextChange =  _formatNextChange(nextTime);
    });
  }

  String _formatNextChange(DateTime next) {
    return '${next.hour.toString().padLeft(2, '0')}:${next.minute.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 200,
            floating: false,
            pinned: true,
            flexibleSpace: FlexibleSpaceBar(
              title: Text('Wallpaper Changer'),
              background: _buildHeroBackground(),
            ),
          ),
          SliverToBoxAdapter(
            child: _buildStatusCard(),
          ),
          SliverToBoxAdapter(
            child: _buildQuickActions(),
          ),
          SliverToBoxAdapter(
            child: SizedBox(height: 16),
          ),
          if (_previewPaths.isNotEmpty)
            SliverToBoxAdapter(
              child: _buildPreviewCarousel(),
            ),
          SliverFillRemaining(
            hasScrollBody: false,
            child: _buildEmptyState(),
          ),
        ],
      ),
      // bottomNavigationBar: BottomNavigationBar(
      //   type: BottomNavigationBarType.fixed,
      //   items: [
      //     BottomNavigationBarItem(icon: Icon(Icons.photo), label: 'Gallery'),
      //     BottomNavigationBarItem(icon: Icon(Icons.settings), label: 'Settings'),
      //   ],
      //   onTap: (index) {
      //     // Navigate: Navigator.pushNamed(context, index == 0 ? '/gallery' : '/settings');
      //   },
      // ),
    );
  }

  Widget _buildHeroBackground() {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Colors.blue.shade400, Colors.purple.shade400],
        ),
      ),
      child: Icon(Icons.wallpaper, size: 80, color: Colors.white70),
    );
  }

  Widget _buildStatusCard() {
    return Card(
      margin: EdgeInsets.all(16),
      child: Padding(
        padding: EdgeInsets.all(20),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildStatItem('Wallpapers', '$_wallpaperCount', Icons.photo_library),
                _buildStatItem('Auto', _autoEnabled ? 'ON' : 'OFF', Icons.autorenew),
                _buildStatItem('Next', _nextChange, Icons.schedule),
              ],
            ),
            SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: () => _changeWallpaperNow(),
              icon: Icon(Icons.refresh),
              label: Text('Change Now'),
              style: ElevatedButton.styleFrom(
                minimumSize: Size(double.infinity, 50),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatItem(String label, String value, IconData icon) {
    return Column(
      children: [
        Icon(icon, color: Colors.grey[600]),
        SizedBox(height: 4),
        Text(value, style: Theme.of(context).textTheme.titleLarge),
        Text(label, style: TextStyle(fontSize: 12, color: Colors.grey[600])),
      ],
    );
  }

  Widget _buildQuickActions() {
    return Card(
      margin: EdgeInsets.symmetric(horizontal: 16),
      child: Padding(
        padding: EdgeInsets.all(16),
        child: Column(
          children: [
            Text('Quick Actions', style: Theme.of(context).textTheme.titleMedium),
            SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _navigateToGallery(),
                    icon: Icon(Icons.add_photo_alternate),
                    label: Text('Add Wallpapers'),
                  ),
                ),
                SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _navigateToSettings(),
                    icon: Icon(Icons.settings),
                    label: Text('Settings'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPreviewCarousel() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: Text('Preview', style: Theme.of(context).textTheme.titleMedium),
        ),
        SizedBox(
          height: 160,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            padding: EdgeInsets.symmetric(horizontal: 16),
            itemCount: _previewPaths.length,
            itemBuilder: (context, index) => Container(
              width: 120,
              margin: EdgeInsets.only(right: 12),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.file(
                  File(_previewPaths[index]),
                  fit: BoxFit.cover,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildEmptyState() {
    if (_wallpaperCount > 0) return SizedBox();

    return Container(
      padding: EdgeInsets.all(40),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.photo_library_outlined, size: 80, color: Colors.grey[400]),
          SizedBox(height: 16),
          Text(
            'No Wallpapers Yet',
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
              color: Colors.grey[700],
            ),
          ),
          SizedBox(height: 8),
          Text(
            'Add images from gallery to get started',
            style: TextStyle(color: Colors.grey[500]),
          ),
          SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: () => _navigateToGallery(),
            icon: Icon(Icons.add),
            label: Text('Add Wallpapers'),
            style: ElevatedButton.styleFrom(
              padding: EdgeInsets.symmetric(horizontal: 32, vertical: 16),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _changeWallpaperNow() async {
    final success = await WallpaperService.changeNextWallpaper();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(success ? 'Wallpaper changed!' : 'No wallpapers available'),
        backgroundColor: success ? Colors.green : Colors.orange,
      ),
    );
    _loadStatus();  // Refresh status
  }

  void _navigateToGallery() {
    Navigator.pushNamed(context, '/gallery');
  }

  void _navigateToSettings() {
    Navigator.pushNamed(context, '/settings');
  }
}
