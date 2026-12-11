import 'dart:io';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/constants/app_constants.dart';
import '../services/local_audio_proxy.dart';
import '../services/lyrics_service.dart';

class SettingsProvider extends ChangeNotifier {
  bool _videoModeEnabled = false;
  int _cacheSizeBytes = 0;
  bool _isCalculatingCache = false;
  bool _isClearingCache = false;

  bool get videoModeEnabled => _videoModeEnabled;
  int get cacheSizeBytes => _cacheSizeBytes;
  bool get isCalculatingCache => _isCalculatingCache;
  bool get isClearingCache => _isClearingCache;

  String get formattedCacheSize {
    if (_cacheSizeBytes <= 0) return '0 B';
    if (_cacheSizeBytes < 1024) return '$_cacheSizeBytes B';
    if (_cacheSizeBytes < 1024 * 1024) {
      return '${(_cacheSizeBytes / 1024).toStringAsFixed(1)} KB';
    }
    return '${(_cacheSizeBytes / (1024 * 1024)).toStringAsFixed(2)} MB';
  }

  SettingsProvider() {
    loadSettings();
  }

  Future<void> loadSettings() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _videoModeEnabled = prefs.getBool(AppConstants.keyVideoModeEnabled) ?? false;
      notifyListeners();
    } catch (_) {}
    await refreshCacheSize();
  }

  Future<void> setVideoModeEnabled(bool enabled) async {
    _videoModeEnabled = enabled;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(AppConstants.keyVideoModeEnabled, enabled);
    } catch (_) {}
  }

  Future<int> _getDirectorySize(Directory dir) async {
    int total = 0;
    try {
      if (!await dir.exists()) return 0;
      await for (final entity in dir.list(recursive: true, followLinks: false)) {
        if (entity is File) {
          try {
            total += await entity.length();
          } catch (_) {}
        }
      }
    } catch (_) {}
    return total;
  }

  Future<void> _clearDirectoryContents(Directory dir) async {
    try {
      if (!await dir.exists()) return;
      await for (final entity in dir.list(followLinks: false)) {
        try {
          await entity.delete(recursive: true);
        } catch (_) {}
      }
    } catch (_) {}
  }

  Future<void> refreshCacheSize() async {
    _isCalculatingCache = true;
    notifyListeners();

    int total = 0;
    try {
      // 1. Flutter temporary directory (video/image/network temp cache)
      final tempDir = await getTemporaryDirectory();
      total += await _getDirectorySize(tempDir);

      // 2. Cached lyrics directory (never touch downloads/!)
      final docDir = await getApplicationDocumentsDirectory();
      final lyricsCacheDir = Directory('${docDir.path}/lyrics_cache');
      total += await _getDirectorySize(lyricsCacheDir);

      // 3. In-memory image cache
      total += PaintingBinding.instance.imageCache.currentSizeBytes;
    } catch (_) {}

    _cacheSizeBytes = total;
    _isCalculatingCache = false;
    notifyListeners();
  }

  /// Clear temporary cache (images, temp streams, proxy URL cache, lyrics cache).
  /// Never removes downloaded offline music/artwork/playlists.
  Future<int> clearCache() async {
    if (_isClearingCache) return 0;
    _isClearingCache = true;
    final freedBefore = _cacheSizeBytes;
    notifyListeners();

    try {
      // 1. In-memory Flutter ImageCache
      PaintingBinding.instance.imageCache.clear();
      PaintingBinding.instance.imageCache.clearLiveImages();

      // 2. Service RAM caches
      LocalAudioProxy().clearUrlCache();
      LyricsService().clearMemoryCache();

      // 3. Temp directory files (clears cached images, network/video temp buffers, leave downloads/ intact)
      final tempDir = await getTemporaryDirectory();
      await _clearDirectoryContents(tempDir);

      // 4. Lyrics cache directory (excluding offline downloaded songs)
      final docDir = await getApplicationDocumentsDirectory();
      final lyricsCacheDir = Directory('${docDir.path}/lyrics_cache');
      await _clearDirectoryContents(lyricsCacheDir);
    } catch (e) {
      print('Error clearing cache: $e');
    }

    _isClearingCache = false;
    await refreshCacheSize();
    return freedBefore;
  }
}
