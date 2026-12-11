import 'dart:async';
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import '../models/song_model.dart';
import 'local_audio_proxy.dart';
import 'lyrics_service.dart';
import 'storage_service.dart';
import 'youtube_music_service.dart';

class DownloadService {
  static final DownloadService _instance = DownloadService._internal();
  factory DownloadService() => _instance;
  DownloadService._internal();

  final StorageService _storageService = StorageService();
  final YoutubeMusicService _ytService = YoutubeMusicService();
  String? _downloadDirCache;

  Future<String> _getDownloadDir() async {
    if (_downloadDirCache != null) return _downloadDirCache!;
    final docDir = await getApplicationDocumentsDirectory();
    final downloadPath = '${docDir.path}/downloads';
    final dir = Directory(downloadPath);
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    _downloadDirCache = downloadPath;
    return downloadPath;
  }

  /// Download a song with streaming progress callback (0.0 to 1.0)
  Future<SongModel?> downloadSong(
    SongModel song, {
    void Function(double progress)? onProgress,
  }) async {
    try {
      await _storageService.init();

      // Check if already downloaded and file exists
      final existing = _storageService.getDownloadedSongs().where((s) => s.id == song.id).firstOrNull;
      if (existing != null && existing.localFilePath != null) {
        final existingFile = File(existing.localFilePath!);
        if (await existingFile.exists()) {
          onProgress?.call(1.0);
          return existing;
        }
      }

      onProgress?.call(0.10);

      // 1. Get audio stream URL (prefer local proxy which handles Tag 18 universal stream, headers, and 403 retries)
      String? streamUrl;
      if (LocalAudioProxy().isRunning) {
        streamUrl = LocalAudioProxy().getStreamUrl(song.id);
      } else {
        streamUrl = await _ytService.getAudioStreamUrl(song.id);
      }

      if (streamUrl == null || streamUrl.isEmpty) {
        throw Exception('Không tìm thấy luồng âm thanh cho bài hát này');
      }

      onProgress?.call(0.15);

      // 2. Prepare file destination
      final downloadDir = await _getDownloadDir();
      final filePath = '$downloadDir/${song.id}.m4a';
      final file = File(filePath);
      if (await file.exists()) {
        await file.delete();
      }

      // 3. Stream download audio with progress (0.15 - 0.85)
      final client = HttpClient();
      final request = await client.getUrl(Uri.parse(streamUrl));
      request.headers.set(
        HttpHeaders.userAgentHeader,
        'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36',
      );
      request.headers.set(HttpHeaders.refererHeader, 'https://www.youtube.com/');
      final response = await request.close();

      if (response.statusCode != HttpStatus.ok && response.statusCode != HttpStatus.partialContent) {
        throw Exception('Lỗi kết nối tải âm thanh: ${response.statusCode}');
      }

      final totalBytes = response.contentLength;
      int downloadedBytes = 0;

      final sink = file.openWrite();
      await response.listen((chunk) {
        downloadedBytes += chunk.length;
        sink.add(chunk);
        if (totalBytes > 0) {
          final progress = 0.15 + (downloadedBytes / totalBytes) * 0.70;
          onProgress?.call(progress.clamp(0.0, 0.85));
        } else {
          final estimated = 0.15 + (downloadedBytes / (4 * 1024 * 1024)) * 0.65;
          onProgress?.call(estimated.clamp(0.15, 0.85));
        }
      }).asFuture();

      await sink.flush();
      await sink.close();
      client.close();

      onProgress?.call(0.88);

      // 4. Download thumbnail image for 100% offline cover display
      String localThumbPath = song.thumbnailUrl;
      try {
        if (song.thumbnailUrl.isNotEmpty &&
            (song.thumbnailUrl.startsWith('http://') || song.thumbnailUrl.startsWith('https://'))) {
          final thumbTarget = '$downloadDir/${song.id}.jpg';
          final thumbClient = HttpClient();
          thumbClient.connectionTimeout = const Duration(seconds: 4);
          final thumbReq = await thumbClient.getUrl(Uri.parse(song.thumbnailUrl));
          final thumbRes = await thumbReq.close();
          if (thumbRes.statusCode == HttpStatus.ok) {
            final thumbFile = File(thumbTarget);
            final thumbSink = thumbFile.openWrite();
            await thumbRes.pipe(thumbSink);
            if (await thumbFile.exists() && await thumbFile.length() > 0) {
              localThumbPath = thumbTarget;
            }
          }
          thumbClient.close();
        }
      } catch (e) {
        print('Thumbnail download note (optional): $e');
      }

      onProgress?.call(0.94);

      // 5. Download and save synchronized lyrics for offline singing
      try {
        final lyrics = await LyricsService().getLyrics(song);
        if (lyrics.hasLyrics) {
          final lrcFile = File('$downloadDir/${song.id}.lrc');
          if (lyrics.hasSynced) {
            final buffer = StringBuffer();
            for (final line in lyrics.lines) {
              final min = line.time.inMinutes.toString().padLeft(2, '0');
              final sec = (line.time.inSeconds % 60).toString().padLeft(2, '0');
              final ms = (line.time.inMilliseconds % 1000 ~/ 10).toString().padLeft(2, '0');
              buffer.writeln('[$min:$sec.$ms]${line.text}');
            }
            await lrcFile.writeAsString(buffer.toString());
          } else if (lyrics.plainLyrics != null) {
            await lrcFile.writeAsString(lyrics.plainLyrics!);
          }
        }
      } catch (e) {
        print('Lyrics download note (optional): $e');
      }

      // 6. Update SongModel with local file path and save to storage
      final downloadedSong = song.copyWith(
        localFilePath: filePath,
        audioUrl: filePath,
        thumbnailUrl: localThumbPath,
      );

      await _storageService.saveDownloadedSong(downloadedSong);
      onProgress?.call(1.0);

      return downloadedSong;
    } catch (e) {
      print('DownloadService error downloading ${song.id}: $e');
      rethrow;
    }
  }

  /// Remove downloaded song file, thumbnail, lyrics, and storage record
  Future<void> deleteDownload(String songId) async {
    try {
      await _storageService.init();
      final downloadDir = await _getDownloadDir();

      // Delete audio
      final audioFile = File('$downloadDir/$songId.m4a');
      if (await audioFile.exists()) {
        await audioFile.delete();
      }

      // Delete thumbnail
      final thumbFile = File('$downloadDir/$songId.jpg');
      if (await thumbFile.exists()) {
        await thumbFile.delete();
      }

      // Delete lyrics
      final lrcFile = File('$downloadDir/$songId.lrc');
      if (await lrcFile.exists()) {
        await lrcFile.delete();
      }

      await _storageService.removeDownloadedSong(songId);
    } catch (e) {
      print('DownloadService error deleting $songId: $e');
    }
  }

  /// Get list of all currently available offline downloaded songs
  Future<List<SongModel>> getDownloadedSongs() async {
    await _storageService.init();
    final downloadDir = await _getDownloadDir();
    final songs = _storageService.getDownloadedSongs();
    final validSongs = <SongModel>[];

    for (final song in songs) {
      final expectedPath = song.localFilePath ?? '$downloadDir/${song.id}.m4a';
      final file = File(expectedPath);
      if (await file.exists()) {
        final thumbFile = File('$downloadDir/${song.id}.jpg');
        final validThumb = (await thumbFile.exists()) ? thumbFile.path : song.thumbnailUrl;
        validSongs.add(song.copyWith(
          localFilePath: expectedPath,
          audioUrl: expectedPath,
          thumbnailUrl: validThumb,
        ));
      }
    }
    return validSongs;
  }

  /// Check if a song is downloaded and available offline
  bool isDownloaded(String songId) {
    return _storageService.isSongDownloaded(songId);
  }
}
