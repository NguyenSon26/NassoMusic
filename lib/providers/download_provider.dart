import 'package:flutter/foundation.dart';
import '../models/song_model.dart';
import '../services/download_service.dart';

class DownloadProvider extends ChangeNotifier {
  final DownloadService _downloadService = DownloadService();

  List<SongModel> _downloadedSongs = [];
  final Map<String, double> _downloadProgress = {}; // songId -> progress (0.0 to 1.0)
  final Set<String> _downloadingIds = {};

  List<SongModel> get downloadedSongs => _downloadedSongs;
  Map<String, double> get downloadProgress => _downloadProgress;

  DownloadProvider() {
    loadDownloads();
  }

  Future<void> loadDownloads() async {
    _downloadedSongs = await _downloadService.getDownloadedSongs();
    notifyListeners();
  }

  bool isDownloaded(String songId) {
    return _downloadedSongs.any((s) => s.id == songId);
  }

  bool isDownloading(String songId) {
    return _downloadingIds.contains(songId);
  }

  double? getProgress(String songId) {
    return _downloadProgress[songId];
  }

  SongModel? getDownloadedSong(String songId) {
    return _downloadedSongs.where((s) => s.id == songId).firstOrNull;
  }

  Future<void> downloadSong(SongModel song) async {
    if (isDownloaded(song.id) || isDownloading(song.id)) return;

    _downloadingIds.add(song.id);
    _downloadProgress[song.id] = 0.05;
    notifyListeners();

    try {
      final downloaded = await _downloadService.downloadSong(
        song,
        onProgress: (p) {
          _downloadProgress[song.id] = p;
          notifyListeners();
        },
      );

      _downloadingIds.remove(song.id);
      _downloadProgress.remove(song.id);

      if (downloaded != null) {
        final idx = _downloadedSongs.indexWhere((s) => s.id == downloaded.id);
        if (idx >= 0) {
          _downloadedSongs[idx] = downloaded;
        } else {
          _downloadedSongs.insert(0, downloaded);
        }
      }
      notifyListeners();
    } catch (e) {
      _downloadingIds.remove(song.id);
      _downloadProgress.remove(song.id);
      notifyListeners();
      rethrow;
    }
  }

  Future<void> deleteDownload(String songId) async {
    await _downloadService.deleteDownload(songId);
    _downloadedSongs.removeWhere((s) => s.id == songId);
    _downloadProgress.remove(songId);
    _downloadingIds.remove(songId);
    notifyListeners();
  }
}
