import 'dart:ui';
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
import 'providers/download_provider.dart';
import 'providers/settings_provider.dart';
import 'ui/screens/main_shell_screen.dart';

late AudioPlayerHandler _audioHandler;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Global error guards to prevent uncaught async/frame exceptions from crashing the app
  FlutterError.onError = (details) {
    FlutterError.presentError(details);
    debugPrint('FlutterError: ${details.exceptionAsString()}');
  };
  PlatformDispatcher.instance.onError = (error, stack) {
    debugPrint('Uncaught platform error: $error');
    return true;
  };

  // Set immersive status bar style & lock portrait
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
  ]);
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
  try {
    await StorageService().init();
  } catch (e) {
    print('StorageService init error: $e');
  }

  // Initialize Local HTTP Audio Proxy (Bypasses YouTube 403 & bot restrictions)
  try {
    await LocalAudioProxy().start();
  } catch (e) {
    print('LocalAudioProxy start error: $e');
  }

  // Initialize Background Audio Service
  try {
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
  } catch (e) {
    print('AudioService init error: $e');
    _audioHandler = AudioPlayerHandler();
  }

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
        ChangeNotifierProvider(
          create: (_) => DownloadProvider(),
        ),
        ChangeNotifierProvider(
          create: (_) => SettingsProvider(),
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
