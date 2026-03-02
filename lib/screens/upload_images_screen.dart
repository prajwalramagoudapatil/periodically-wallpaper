import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:periodically_wallpaper/services/wallpaper_service.dart';

class ImagePickerScreen extends StatefulWidget {
  const ImagePickerScreen({super.key});

  @override
  ImagePickerScreenState createState() => ImagePickerScreenState();
}

class ImagePickerScreenState extends State<ImagePickerScreen> {
  List<File> selectedImages = [];
  // List<String> _imagePaths = [];
  static const String _prefsKey = 'wallpaper_paths';


  final ImagePicker _picker = ImagePicker();

  // App's persistent folder
  static const String _appFolderName = 'wallpaper_changer';

  @override
  void initState() {
    // TODO: implement initState
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Select Wallpapers (${selectedImages.length})'),
      ),
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
             if (selectedImages.isEmpty)
                Expanded(
                  child: Column(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Text('No Images Selected'),
                    ElevatedButton(
                      onPressed: _pickMultipleImages,
                      child: Text('Select from Gallery'),
                    ),]),
                )
              else
                      Expanded(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: GridView.builder(
                              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: 3,
                                crossAxisSpacing: 8,
                                mainAxisSpacing: 8,
                                ),
                              itemCount: selectedImages.length,
                              itemBuilder: (context, index) => Stack(
                            children: [
                              ClipRRect(
                                borderRadius: BorderRadius.circular(8),
                                child: Image.file(
                                  // File(_imagePaths[index]),
                                  selectedImages[index],
                                fit: BoxFit.cover,
                                width: double.infinity,
                                height: double.infinity,
                              ),
                            ),
                            Positioned(
                              top: 4,
                              right: 4,
                              child: Checkbox(
                                value: true,
                                onChanged: null,
                              ),
                            ),
                                                    ],),
                                                    ),
                          ),
                        Padding(
                          padding: const EdgeInsets.only(bottom: 16.0, top: 3),
                          child: ElevatedButton(
                            style: ButtonStyle(
                              backgroundColor: WidgetStatePropertyAll(Colors.lightBlueAccent),
                                foregroundColor: WidgetStatePropertyAll(Colors.white),
                                fixedSize: WidgetStatePropertyAll(Size(200, 50)),
                            ),
                            onPressed: selectedImages.isEmpty ? null : _saveToAppFolder,
                            child: Text('Save'),
                          ),
                        ),
                                            ],
                                          ),
                      )

          ],
        ),
      ),
    );
  }

  Future<void> _pickMultipleImages() async {
    try {
      final List<XFile> images = await _picker.pickMultiImage(
        imageQuality: 85,  // Optimize size
        maxWidth: 1920,
        maxHeight: 1920,
        limit: 20,  // Max 20 images
      );

      if (images.isNotEmpty) {
        setState(() {
          selectedImages = images.map((xFile) => File(xFile.path)).toList();
        });
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e')),
      );
    }
  }

  Future<void> _saveToAppFolder() async {
    final appDir = await getApplicationDocumentsDirectory();
    final appFolder = Directory('${appDir.path}/$_appFolderName');

    // Create app folder if doesn't exist
    if (!await appFolder.exists()) {
      await appFolder.create(recursive: true);
    }

    List<File> savedImages = [];
    for (var image in selectedImages) {
      final name = 'wallpaper_${DateTime.now().millisecondsSinceEpoch}.jpg';
      final newPath = '${appFolder.path}/$name';
      await image.copy(newPath);
      savedImages.add(File(newPath));
    }

    await WallpaperService.saveImagePaths(savedImages.map((f) => f.path).toList());


    // Navigate back with saved paths or use callback
    // Navigator.pop(context, savedImages.map((f) => f.path).toList());

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Saved ${savedImages.length} images to app folder')),
    );
  }
}
