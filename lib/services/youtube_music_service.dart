import 'dart:async';
import 'package:youtube_explode_dart/youtube_explode_dart.dart';
import '../models/song_model.dart';

class YoutubeMusicService {
  static final YoutubeMusicService _instance = YoutubeMusicService._internal();
  factory YoutubeMusicService() => _instance;
  YoutubeMusicService._internal();

  final YoutubeExplode _yt = YoutubeExplode();

  // Cache for resolved audio URLs to prevent redundant network manifest requests
  final Map<String, String> _audioUrlCache = {};

  /// Search songs on YouTube by keywords
  Future<List<SongModel>> searchSongs(String query, {int limit = 25}) async {
    try {
      final searchResults = await _yt.search.search(query);
      final List<SongModel> songs = [];

      for (final item in searchResults) {
        // Filter out live streams or very long content (> 25 mins) unless requested
        final duration = item.duration ?? Duration.zero;
        if (duration.inMinutes > 25) continue;

        songs.add(_videoToSongModel(item));
        if (songs.length >= limit) break;
      }

      return songs;
    } catch (e) {
      print('Error searching YouTube songs: $e');
      return [];
    }
  }

  /// Get direct audio stream URL from YouTube (No ads, direct stream)
  Future<String?> getAudioStreamUrl(String videoId) async {
    if (_audioUrlCache.containsKey(videoId)) {
      return _audioUrlCache[videoId];
    }

    try {
      final manifest = await _yt.videos.streamsClient.getManifest(videoId);
      
      // Get audio-only streams and pick highest bitrate
      final audioStreams = manifest.audioOnly;
      if (audioStreams.isEmpty) return null;

      final highestBitrateStream = audioStreams.withHighestBitrate();
      final url = highestBitrateStream.url.toString();

      _audioUrlCache[videoId] = url;
      return url;
    } catch (e) {
      print('Error getting audio stream for $videoId: $e');
      return null;
    }
  }

  /// Get trending / featured songs for the Home screen
  Future<List<SongModel>> getTrendingSongs() async {
    return searchSongs('Top Hits Vietnam Vpop chill trending', limit: 20);
  }

  /// Get curated songs by genre query
  Future<List<SongModel>> getSongsByGenre(String query, {int limit = 20}) async {
    return searchSongs(query, limit: limit);
  }

  /// Get related tracks for auto-play infinite radio
  Future<List<SongModel>> getRelatedSongs(String videoId, {int limit = 10}) async {
    try {
      final video = await _yt.videos.get(videoId);
      final relatedVideos = await _yt.videos.getRelatedVideos(video);
      if (relatedVideos == null) return [];

      final List<SongModel> songs = [];
      for (final item in relatedVideos) {
        final duration = item.duration ?? Duration.zero;
        if (duration.inMinutes > 25) continue;

        songs.add(_videoToSongModel(item));
        if (songs.length >= limit) break;
      }
      return songs;
    } catch (e) {
      print('Error fetching related songs for $videoId: $e');
      return [];
    }
  }

  /// Map YouTube Video object to clean SongModel
  SongModel _videoToSongModel(Video video) {
    // Pick the best thumbnail available
    String thumb = video.thumbnails.highResUrl;
    if (thumb.isEmpty) {
      thumb = video.thumbnails.mediumResUrl;
    }
    if (thumb.isEmpty) {
      thumb = video.thumbnails.lowResUrl;
    }

    // Clean artist name / channel name
    String artist = video.author;
    if (artist.endsWith(' - Topic')) {
      artist = artist.replaceAll(' - Topic', '');
    }

    return SongModel(
      id: video.id.value,
      title: _cleanTitle(video.title),
      artist: artist,
      duration: video.duration ?? Duration.zero,
      thumbnailUrl: thumb,
      viewCount: video.engagement.viewCount,
      uploadDate: video.uploadDate?.toIso8601String(),
    );
  }

  /// Clean title from redundant tags like (Official Music Video), [MV], etc.
  String _cleanTitle(String raw) {
    return raw
        .replaceAll(RegExp(r'\[(Official\s*MV|MV|Official\s*Music\s*Video|Audio|Official\s*Audio|Lyrics|Lyric\s*Video|HD|4K)\]', caseSensitive: false), '')
        .replaceAll(RegExp(r'\((Official\s*MV|MV|Official\s*Music\s*Video|Audio|Official\s*Audio|Lyrics|Lyric\s*Video|HD|4K)\)', caseSensitive: false), '')
        .replaceAll(RegExp(r'\s{2,}'), ' ')
        .trim();
  }

  void dispose() {
    _yt.close();
  }
}
