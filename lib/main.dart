import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:audio_service/audio_service.dart';
import 'package:audio_session/audio_session.dart';
import 'core/theme/app_theme.dart';
import 'core/constants/app_constants.dart';
import 'services/audio_player_handler.dart';
import 'services/storage_service.dart';
import 'services/local_audio_proxy.dart';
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

  // Configure high-fidelity Music AudioSession (Stereo, high sample rate, eliminates crackles)
  try {
    final session = await AudioSession.instance;
    await session.configure(const AudioSessionConfiguration.music());
  } catch (e) {
    print('AudioSession configure error: $e');
  }

  // Initialize Storage Service (SharedPreferences)
  await StorageService().init();

  // Initialize Local HTTP Audio Proxy (Bypasses YouTube 403 & bot restrictions)
  await LocalAudioProxy().start();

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
