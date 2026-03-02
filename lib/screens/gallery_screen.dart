import 'dart:io';

import 'package:flutter/material.dart';
import '../services/wallpaper_service.dart';

class GalleryScreen extends StatefulWidget {
  const GalleryScreen({super.key});

  @override
  GalleryScreenState createState() => GalleryScreenState();
}

class GalleryScreenState extends State<GalleryScreen> {
  int _wallpaperCount = 0;

  List<String> _previewPaths = [];

  @override
  void initState() {
    super.initState();
    _loadStatus();
  }

  Future<void> _loadStatus() async {
    await WallpaperService.loadSavedImages();
    final settings = await WallpaperService.getSettings();

    final wallpapers = await WallpaperService.getSavedWallpapers();
    setState(() {
      _wallpaperCount = wallpapers.length;
      _previewPaths = wallpapers.map((f) => f.path).toList();
     
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Select Wallpapers ($_wallpaperCount)'),
        actions: [

        ],
      ),
      body: CustomScrollView(
        slivers: [

          SliverToBoxAdapter(
            child: SizedBox(height: 16),
          ),
          if (_previewPaths.isNotEmpty) ...[
            // Preview section as separate sliver
            SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.fromLTRB(16, 16, 16, 8),
                child: Text(
                  'Preview',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
            ),
            SliverGrid(  // Use SliverGrid directly
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                crossAxisSpacing: 8,
                mainAxisSpacing: 8,
              ),
              delegate: SliverChildBuilderDelegate(
                    (context, index) => Container(
                  // Your image preview widget
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(8),
                    image: DecorationImage(
                      image: FileImage(File(_previewPaths[index])),
                      fit: BoxFit.cover,
                    ),
                  ),
                ),
                childCount: _previewPaths.length,
              ),
            ),
            SliverToBoxAdapter(child: SizedBox(height: 16)),
          ],
          SliverToBoxAdapter(
            child: ElevatedButton(
                onPressed: (){
                  Navigator.pushNamed(context, '/image_picker');
                },
                child: Text('Upload Images'),
            ),
          ),
          SliverFillRemaining(
            hasScrollBody: false,
            child: _buildEmptyState(),
          ),
        ],
      ),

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
    Navigator.pushNamed(context, '/image_picker');
  }

  Widget _buildPreviewCarousel() {
    return
        Flexible(
          // height: 460,
          child: GridView.builder(
            physics: NeverScrollableScrollPhysics(),
            shrinkWrap: true,
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              crossAxisSpacing: 8,
              mainAxisSpacing: 8,
            ),
            // padding: EdgeInsets.symmetric(horizontal: 16),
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
        );
  }

  void _navigateToSettings() {
    Navigator.pushNamed(context, '/settings');
  }
}
