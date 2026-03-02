import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:periodically_wallpaper/screens/gallery_screen.dart';
import 'package:periodically_wallpaper/services/wallpaper_service.dart';
import 'package:periodically_wallpaper/screens/settings_screen.dart';
import 'package:periodically_wallpaper/screens/home_screen.dart';
import 'package:periodically_wallpaper/screens/upload_images_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:workmanager/workmanager.dart';
import 'services/wallpaper_service.dart';


void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize Workmanager
  await Workmanager().initialize(
    callbackDispatcher,
  );

  runApp(const MyApp());
}


@pragma('vm:entry-point')
void callbackDispatcher() {
  Workmanager().executeTask((task, inputData) async {
    try {
      final prefs = await SharedPreferences.getInstance();

      // Get the interval passed from the UI (defaulting to 15 mins if null)
      final int intervalMs = inputData?['intervalMs'] ?? 900000;

      // Logic: Calculate and store the next change time
      final nextTime = DateTime.now().add(Duration(milliseconds: intervalMs));
      await prefs.setInt("next_change_time_key", nextTime.millisecondsSinceEpoch);

      // 2. Call your wallpaper function
      // NOTE: changeNextWallpaper() must be accessible here (static or top-level)
      await WallpaperService.changeNextWallpaper();

      return Future.value(true);
    } catch (e) {
      return Future.value(false);
    }
  });
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  // This widget is the root of your application.
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Periodically Wallpaper',
      theme: ThemeData(
        colorScheme: .fromSeed(seedColor: Colors.deepPurple),
      ),
      // home: const MyHomePage(title: 'Flutter Demo Home Page'),

      initialRoute: '/',
      routes: {
        '/': (context) => MyHomePage(title: 'Raama'),
        '/gallery': (context) => GalleryScreen(),
        '/settings': (context) => SettingsScreen(),
        '/image_picker': (context) => ImagePickerScreen(),
      },
    );
  }
}

class MyHomePage extends StatefulWidget {
  const MyHomePage({super.key, required this.title});

  final String title;

  @override
  State<MyHomePage> createState() => _MyHomePageState();
}

class _MyHomePageState extends State<MyHomePage> {
  int _currentIndex = 0;
  final screens = [
    HomeScreen(),
    GalleryScreen(),
    SettingsScreen(),
  ];

  @override
  void initState() {
    // TODO: implement initState
    super.initState();
    // requestPermissions();
  }

  Future<bool> requestPermissions() async {
    Map<Permission, PermissionStatus> statuses = await [
      Permission.storage,
      Permission.photos,  // Android 13+
      Permission.manageExternalStorage,
    ].request();
    return statuses.values.every((status) => status.isGranted);
  }

  @override
  Widget build(BuildContext context) {

    return Scaffold(
      // appBar: AppBar(
      //
      //   backgroundColor: Theme.of(context).colorScheme.inversePrimary,
      //
      //   title: Text(widget.title),
      // ),
      body: screens[_currentIndex],
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: (index) {
          // Navigator.push(context, MaterialPageRoute(builder: (context) => screens[index]));
          setState(() => _currentIndex = index);
        },
        items: [
          BottomNavigationBarItem(icon: Icon(Icons.home), label: 'Home'),
          BottomNavigationBarItem(icon: Icon(Icons.photo), label: 'Gallery'),
          BottomNavigationBarItem(icon: Icon(Icons.settings), label: 'Settings'),
        ],
      ),
    );
  }
}
