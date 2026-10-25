import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:audio_service/audio_service.dart';
import 'core/theme/app_theme.dart';
import 'core/constants/app_constants.dart';
import 'services/audio_player_handler.dart';
import 'services/storage_service.dart';
import 'providers/audio_player_provider.dart';
import 'providers/library_provider.dart';
import 'providers/search_provider.dart';
import 'ui/screens/main_shell_screen.dart';

late AudioPlayerHandler _audioHandler;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Set immersive status bar style
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      systemNavigationBarColor: Colors.black,
      systemNavigationBarIconBrightness: Brightness.light,
    ),
  );

  // Initialize Storage Service (SharedPreferences)
  await StorageService().init();

  // Initialize Background Audio Service
  _audioHandler = await AudioService.init(
    builder: () => AudioPlayerHandler(),
    config: const AudioServiceConfig(
      androidNotificationChannelId: 'com.nasso.music.audio',
      androidNotificationChannelName: 'NassoMusic Playback',
      androidNotificationChannelDescription: 'Điều khiển trình phát nhạc NassoMusic',
      androidNotificationOngoing: true,
      androidStopForegroundOnPause: true,
      androidNotificationIcon: 'mipmap/ic_launcher',
    ),
  );

  runApp(const NassoMusicApp());
}

class NassoMusicApp extends StatelessWidget {
  const NassoMusicApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (_) => AudioPlayerProvider(_audioHandler),
        ),
        ChangeNotifierProvider(
          create: (_) => LibraryProvider(),
        ),
        ChangeNotifierProvider(
          create: (_) => SearchProvider(),
        ),
      ],
      child: MaterialApp(
        title: AppConstants.appName,
        debugShowCheckedModeBanner: false,
        theme: AppTheme.darkTheme,
        themeMode: ThemeMode.dark,
        home: const MainShellScreen(),
      ),
    );
  }
}
