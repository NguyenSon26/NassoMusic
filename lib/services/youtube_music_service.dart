import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:youtube_explode_dart/youtube_explode_dart.dart';
import '../models/song_model.dart';
import '../core/constants/curated_catalog.dart';

class YoutubeMusicService {
  static final YoutubeMusicService _instance = YoutubeMusicService._internal();
  factory YoutubeMusicService() => _instance;
  YoutubeMusicService._internal();

  final YoutubeExplode _yt = YoutubeExplode();

  // Cache for resolved audio URLs to prevent redundant network manifest requests
  final Map<String, String> _audioUrlCache = {};

  /// Search songs on YouTube by keywords
  Future<List<SongModel>> searchSongs(String query, {int limit = 25}) async {
    // If on web or live query fails, use fallback curated search
    if (kIsWeb) {
      final curatedResults = CuratedCatalog.search(query);
      if (curatedResults.isNotEmpty) return curatedResults;
    }

    try {
      final searchResults = await _yt.search.search(query).timeout(const Duration(seconds: 5));
      final List<SongModel> songs = [];

      for (final item in searchResults) {
        final duration = item.duration ?? Duration.zero;
        if (duration.inMinutes > 25) continue;

        songs.add(_videoToSongModel(item));
        if (songs.length >= limit) break;
      }

      if (songs.isEmpty) {
        return CuratedCatalog.search(query);
      }

      return songs;
    } catch (e) {
      print('Error searching YouTube songs (fallback to curated): $e');
      final fallback = CuratedCatalog.search(query);
      return fallback.isNotEmpty ? fallback : CuratedCatalog.getAllCurated().take(limit).toList();
    }
  }

  /// Get direct audio stream URL from YouTube (No ads, direct stream)
  Future<String?> getAudioStreamUrl(String videoId) async {
    if (_audioUrlCache.containsKey(videoId)) {
      return _audioUrlCache[videoId];
    }

    try {
      final manifest = await _yt.videos.streamsClient.getManifest(videoId).timeout(const Duration(seconds: 6));
      
      // Get audio-only streams and pick highest bitrate
      final audioStreams = manifest.audioOnly;
      if (audioStreams.isNotEmpty) {
        final highestBitrateStream = audioStreams.withHighestBitrate();
        final url = highestBitrateStream.url.toString();
        _audioUrlCache[videoId] = url;
        return url;
      }
    } catch (e) {
      print('Error getting audio stream for $videoId (CORS/network): $e');
    }

    // Web Fallback: Public Invidious / Piped audio stream without CORS lock
    final webFallbackUrl = 'https://invidious.jing.rocks/latest_version?id=$videoId&itag=140';
    _audioUrlCache[videoId] = webFallbackUrl;
    return webFallbackUrl;
  }

  /// Get trending / featured songs for the Home screen
  Future<List<SongModel>> getTrendingSongs() async {
    if (kIsWeb) {
      return CuratedCatalog.trendingSongs;
    }
    try {
      final live = await searchSongs('Top Hits Vietnam Vpop chill trending', limit: 20);
      return live.isNotEmpty ? live : CuratedCatalog.trendingSongs;
    } catch (_) {
      return CuratedCatalog.trendingSongs;
    }
  }

  /// Get curated songs by genre query
  Future<List<SongModel>> getSongsByGenre(String query, {int limit = 20}) async {
    final lower = query.toLowerCase();
    if (lower.contains('lofi') || lower.contains('relax') || lower.contains('study')) {
      return CuratedCatalog.lofiSongs;
    }
    if (lower.contains('vpop') || lower.contains('vietnam')) {
      return CuratedCatalog.vpopSongs;
    }
    if (lower.contains('anime') || lower.contains('jpop') || lower.contains('j-pop')) {
      return CuratedCatalog.animeSongs;
    }

    try {
      final live = await searchSongs(query, limit: limit);
      return live.isNotEmpty ? live : CuratedCatalog.getAllCurated().take(limit).toList();
    } catch (_) {
      return CuratedCatalog.getAllCurated().take(limit).toList();
    }
  }

  /// Get related tracks for auto-play infinite radio
  Future<List<SongModel>> getRelatedSongs(String videoId, {int limit = 10}) async {
    try {
      final video = await _yt.videos.get(videoId).timeout(const Duration(seconds: 5));
      final relatedVideos = await _yt.videos.getRelatedVideos(video);
      if (relatedVideos == null || relatedVideos.isEmpty) {
        return CuratedCatalog.getAllCurated().take(limit).toList();
      }

      final List<SongModel> songs = [];
      for (final item in relatedVideos) {
        final duration = item.duration ?? Duration.zero;
        if (duration.inMinutes > 25) continue;

        songs.add(_videoToSongModel(item));
        if (songs.length >= limit) break;
      }
      return songs.isNotEmpty ? songs : CuratedCatalog.getAllCurated().take(limit).toList();
    } catch (e) {
      print('Error fetching related songs for $videoId: $e');
      return CuratedCatalog.getAllCurated().take(limit).toList();
    }
  }

  /// Map YouTube Video object to clean SongModel
  SongModel _videoToSongModel(Video video) {
    String thumb = video.thumbnails.highResUrl;
    if (thumb.isEmpty) {
      thumb = video.thumbnails.mediumResUrl;
    }
    if (thumb.isEmpty) {
      thumb = video.thumbnails.lowResUrl;
    }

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

  /// Clean title from redundant tags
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
