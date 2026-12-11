import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:youtube_explode_dart/youtube_explode_dart.dart';
import '../models/song_model.dart';

class YoutubeMusicService {
  static final YoutubeMusicService _instance = YoutubeMusicService._internal();
  factory YoutubeMusicService() => _instance;
  YoutubeMusicService._internal();

  final YoutubeExplode _yt = YoutubeExplode();

  static const String _browserUa =
      'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/124.0.0.0 Safari/537.36';

  /// Search songs on YouTube by keywords, using resilient dual-engine search (SearchContent + Innertube WEB fallback)
  Future<List<SongModel>> searchSongs(String query, {int limit = 25}) async {
    final cleanQuery = query.replaceAll('%20', ' ').trim();
    if (cleanQuery.isEmpty) return [];

    // Automatically map broad category / genre queries that commonly yield non-song compilations
    String actualSearchQuery = cleanQuery;
    final queryLower = cleanQuery.toLowerCase();
    if (queryLower == 'lo-fi chill & relax' ||
        queryLower == 'lofi chill & relax' ||
        queryLower == 'lo-fi chill' ||
        queryLower == 'lofi chill' ||
        queryLower == 'lofi' ||
        queryLower == 'lo-fi') {
      actualSearchQuery = 'lofi việt nam official mv';
    } else if (queryLower == 'v-pop thịnh hành' ||
        queryLower == 'vpop thịnh hành' ||
        queryLower == 'vpop' ||
        queryLower == 'v-pop') {
      actualSearchQuery = 'vpop official music video';
    } else if (queryLower == 'pop us-uk hits' ||
        queryLower == 'us-uk' ||
        queryLower == 'us uk') {
      actualSearchQuery = 'us uk pop hits official';
    } else if (queryLower == 'anime & j-pop' ||
        queryLower == 'j-pop' ||
        queryLower == 'jpop') {
      actualSearchQuery = 'anime ost official audio';
    } else if (queryLower == 'edm & bass boosted' || queryLower == 'edm') {
      actualSearchQuery = 'edm festival official';
    } else if (queryLower == 'acoustic & coffee' || queryLower == 'acoustic') {
      actualSearchQuery = 'acoustic cover việt nam official';
    } else if (queryLower == 'rap việt tuyển chọn' || queryLower == 'rap việt') {
      actualSearchQuery = 'rap việt official music video';
    } else if (queryLower == 'piano & không lời' || queryLower == 'piano') {
      actualSearchQuery = 'piano cover official';
    }

    final List<SongModel> songs = [];
    final List<SongModel> relaxedBackup = [];

    void collectCandidate(SongModel candidate, {required bool isLive}) {
      if (isLive) return;
      if (songs.any((s) => s.id == candidate.id)) return;

      if (_isMusicCandidate(
        title: candidate.title,
        author: candidate.artist,
        duration: candidate.duration,
        isLive: isLive,
      )) {
        songs.add(candidate);
      } else if (_isMusicCandidate(
        title: candidate.title,
        author: candidate.artist,
        duration: candidate.duration,
        isLive: isLive,
        strictKeywords: false,
      )) {
        if (!relaxedBackup.any((s) => s.id == candidate.id)) {
          relaxedBackup.add(candidate);
        }
      }
    }

    // 1. Primary Engine: youtube_explode SearchContent (handles Playlist/Mix cards cleanly without returning 0!)
    try {
      var searchList = await _yt.search
          .searchContent(actualSearchQuery)
          .timeout(const Duration(seconds: 8));
      int pageCount = 0;

      while (pageCount < 2 && songs.length < limit) {
        pageCount++;
        for (final item in searchList) {
          if (item is SearchVideo) {
            final model = _searchVideoToSongModel(item);
            collectCandidate(model, isLive: item.isLive);
            if (songs.length >= limit) break;
          }
        }

        if (songs.length >= limit || songs.length >= 15) break;

        try {
          final nextBatch = await searchList
              .nextPage()
              .timeout(const Duration(seconds: 6));
          if (nextBatch == null || nextBatch.isEmpty) break;
          searchList = nextBatch;
        } catch (_) {
          break;
        }
      }
    } catch (e) {
      print('Primary searchContent error for "$actualSearchQuery": $e');
    }

    // 2. Fallback Engine: Direct YouTube WEB Innertube JSON Search (if primary failed or returned too few)
    if (songs.length < 5) {
      try {
        final innertubeHits = await _searchViaInnertubeWeb(actualSearchQuery, limit: limit);
        for (final entry in innertubeHits) {
          collectCandidate(entry, isLive: false);
          if (songs.length >= limit) break;
        }
      } catch (e) {
        print('Innertube WEB fallback error for "$actualSearchQuery": $e');
      }
    }

    // 3. Relaxed fallback if all results were filtered solely by strict non-music keywords
    if (songs.isEmpty && relaxedBackup.isNotEmpty) {
      songs.addAll(relaxedBackup.take(limit));
    }

    // 4. Secondary query fallback if still completely empty (e.g., query only hit long mixes)
    if (songs.isEmpty) {
      final fallbackQuery = queryLower.contains('lofi') || queryLower.contains('lo-fi')
          ? 'lofi việt nam bài hát'
          : '$cleanQuery official audio';
      try {
        final fallbackList = await _yt.search
            .searchContent(fallbackQuery)
            .timeout(const Duration(seconds: 7));
        for (final item in fallbackList) {
          if (item is SearchVideo) {
            final model = _searchVideoToSongModel(item);
            collectCandidate(model, isLive: item.isLive);
            if (songs.length >= limit) break;
          }
        }
      } catch (_) {}

      if (songs.isEmpty) {
        try {
          final innertubeFallback = await _searchViaInnertubeWeb(fallbackQuery, limit: limit);
          for (final entry in innertubeFallback) {
            collectCandidate(entry, isLive: false);
            if (songs.length >= limit) break;
          }
        } catch (_) {}
      }

      if (songs.isEmpty && relaxedBackup.isNotEmpty) {
        songs.addAll(relaxedBackup.take(limit));
      }
    }

    // Prioritize songs whose title or artist matches the query words
    final queryTokens = queryLower.split(RegExp(r'\s+')).where((t) => t.isNotEmpty).toList();
    if (queryTokens.isNotEmpty && songs.length > 1) {
      songs.sort((a, b) {
        final aScore = _computeMatchScore(a, queryTokens, queryLower);
        final bScore = _computeMatchScore(b, queryTokens, queryLower);
        return bScore.compareTo(aScore);
      });
    }

    return songs;
  }

  /// Direct YouTube WEB Innertube Search parser (guarantees search uptime regardless of library scraper quirks)
  Future<List<SongModel>> _searchViaInnertubeWeb(String query, {int limit = 25}) async {
    final client = HttpClient();
    client.connectionTimeout = const Duration(seconds: 6);
    try {
      final req = await client
          .postUrl(Uri.parse('https://www.youtube.com/youtubei/v1/search?prettyPrint=false'))
          .timeout(const Duration(seconds: 7));
      req.headers.set(HttpHeaders.userAgentHeader, _browserUa);
      req.headers.set(HttpHeaders.contentTypeHeader, 'application/json; charset=utf-8');
      req.add(utf8.encode(jsonEncode({
        'context': {
          'client': {
            'clientName': 'WEB',
            'clientVersion': '2.20240717.01.00',
            'hl': 'vi',
            'gl': 'VN',
          }
        },
        'query': query,
      })));

      final res = await req.close().timeout(const Duration(seconds: 7));
      if (res.statusCode != HttpStatus.ok) return [];

      final body = await res.transform(utf8.decoder).join();
      final json = jsonDecode(body);
      final renderers = <Map<String, dynamic>>[];
      _extractVideoRenderers(json, renderers);

      final out = <SongModel>[];
      for (final r in renderers) {
        final videoId = r['videoId']?.toString() ?? '';
        if (videoId.isEmpty) continue;

        final durText = r['lengthText']?['simpleText']?.toString() ?? '';
        if (durText.isEmpty) continue; // Live broadcasts / upcoming premieres omit lengthText
        final dur = _parseDurationText(durText);

        final titleRuns = r['title']?['runs'] as List<dynamic>?;
        final rawTitle = titleRuns?.map((e) => e['text']?.toString() ?? '').join().trim() ?? '';
        if (rawTitle.isEmpty) continue;

        final ownerRuns = (r['ownerText']?['runs'] ?? r['longBylineText']?['runs']) as List<dynamic>?;
        String artist = ownerRuns?.map((e) => e['text']?.toString() ?? '').join().trim() ?? '';
        if (artist.endsWith(' - Topic')) {
          artist = artist.replaceAll(' - Topic', '');
        }
        if (artist.isEmpty) artist = 'YouTube Music';

        // Clean standard JPEG thumbnail URL (avoids ?sqp= AVIF responses unsupported by Flutter Image.network)
        final thumbUrl = 'https://i.ytimg.com/vi/$videoId/hqdefault.jpg';

        // Parse view count text like "1.234.567 lượt xem" or "1,234,567 views"
        final viewStr = r['viewCountText']?['simpleText']?.toString() ?? '';
        final digitsOnly = viewStr.replaceAll(RegExp(r'[^0-9]'), '');
        final views = int.tryParse(digitsOnly) ?? 0;

        out.add(SongModel(
          id: videoId,
          title: _cleanTitle(rawTitle),
          artist: artist,
          duration: dur,
          thumbnailUrl: thumbUrl,
          viewCount: views,
        ));
        if (out.length >= limit + 10) break;
      }
      return out;
    } finally {
      client.close();
    }
  }

  void _extractVideoRenderers(dynamic node, List<Map<String, dynamic>> out) {
    if (node is Map<String, dynamic>) {
      if (node.containsKey('videoRenderer') && node['videoRenderer'] is Map<String, dynamic>) {
        out.add(node['videoRenderer'] as Map<String, dynamic>);
        return;
      }
      for (final val in node.values) {
        _extractVideoRenderers(val, out);
      }
    } else if (node is List) {
      for (final item in node) {
        _extractVideoRenderers(item, out);
      }
    }
  }

  /// Get search query suggestions as user types from Google Suggest endpoint (ultra-fast & reliable)
  Future<List<String>> getQuerySuggestions(String query) async {
    final cleanQuery = query.replaceAll('%20', ' ').trim();
    if (cleanQuery.isEmpty) return [];
    final client = HttpClient();
    client.connectionTimeout = const Duration(seconds: 4);
    try {
      final uri = Uri.parse(
        'https://suggestqueries.google.com/complete/search?client=firefox&ds=yt&hl=vi&gl=vn&q=${Uri.encodeComponent(cleanQuery)}',
      );
      final req = await client.getUrl(uri).timeout(const Duration(seconds: 4));
      final resp = await req.close().timeout(const Duration(seconds: 4));
      final body = await resp.transform(utf8.decoder).join();

      final data = jsonDecode(body);
      if (data is List && data.length > 1 && data[1] is List) {
        return (data[1] as List)
            .map((e) => e.toString())
            .where((s) => !s.toLowerCase().contains('livestream') && !s.toLowerCase().contains('trực tiếp'))
            .take(8)
            .toList();
      }
    } catch (e) {
      print('Error getting search suggestions for "$query": $e');
    } finally {
      client.close();
    }
    return [];
  }

  Duration _parseDurationText(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return Duration.zero;
    final parts = trimmed.split(':').map((e) => int.tryParse(e)).toList();
    if (parts.any((p) => p == null)) return Duration.zero;
    if (parts.length == 2) {
      return Duration(minutes: parts[0]!, seconds: parts[1]!);
    } else if (parts.length == 3) {
      return Duration(hours: parts[0]!, minutes: parts[1]!, seconds: parts[2]!);
    }
    return Duration.zero;
  }

  /// Validate if an entry is a legitimate music song rather than a livestream, vlog, or multi-hour mix
  bool _isMusicCandidate({
    required String title,
    required String author,
    required Duration duration,
    required bool isLive,
    bool strictKeywords = true,
  }) {
    // 1. Strictly exclude livestreams and ongoing broadcasts
    if (isLive) return false;

    // 2. Duration filter: exclude YouTube Shorts (< 25s) and >25 min mixes/podcasts
    if (duration.inSeconds > 0) {
      if (duration.inSeconds < 25 || duration.inMinutes > 25) return false;
    }

    final titleLower = title.toLowerCase();
    final authorLower = author.toLowerCase();

    // Always exclude explicit livestreams & 24/7 radios
    const liveKeywords = ['livestream', 'live stream', 'trực tiếp', 'phát trực tiếp', '24/7', '🔴'];
    for (final kw in liveKeywords) {
      if (titleLower.contains(kw) || authorLower.contains(kw)) return false;
    }

    if (!strictKeywords) return true;

    // Exclude podcasts, episodes (without breaking songs like "Tập Cô Đơn"), news, gaming, workout, multi-hour mixes
    if (RegExp(r'\b(full\s*tập|tập\s*\d+|tập\s*cuối)\b').hasMatch(titleLower)) {
      return false;
    }

    const excludedKeywords = [
      'tin tức', 'thời sự', 'vlog', 'phỏng vấn', 'talkshow', 'talk show', 'podcast',
      'hài kịch', 'gameplay', 'gaming', 'unboxing', 'đập hộp',
      'phim ngắn', 'web drama', 'tóm tắt phim', 'review phim',
      'fitness', 'workout', 'giảm mỡ', 'giảm cân', 'belly fat', 'yoga', 'bài tập',
      'mukbang', 'nấu ăn', 'recipe',
      '1 hour', '2 hours', '3 hours', '10 hours', '1 tiếng', '2 tiếng', '3 tiếng', '10 tiếng',
    ];

    for (final kw in excludedKeywords) {
      if (titleLower.contains(kw) || authorLower.contains(kw)) return false;
    }

    return true;
  }

  /// Check if a Video object is a legitimate music track (used for related videos)
  bool _isMusicSong(Video video) {
    return _isMusicCandidate(
      title: video.title,
      author: video.author,
      duration: video.duration ?? Duration.zero,
      isLive: video.isLive,
    );
  }

  /// Compute relevance match score for sorting results
  int _computeMatchScore(SongModel song, List<String> tokens, String fullQuery) {
    int score = 0;
    final title = song.title.toLowerCase();
    final artist = song.artist.toLowerCase();

    if (title.contains(fullQuery)) score += 50;
    if (artist.contains(fullQuery)) score += 30;

    for (final t in tokens) {
      if (title.contains(t)) score += 10;
      if (artist.contains(t)) score += 6;
    }

    if (artist.contains('official') || artist.contains('vevo') || song.artist.endsWith(' - Topic')) {
      score += 5;
    }

    if (title.contains('mv') ||
        title.contains('official') ||
        title.contains('audio') ||
        title.contains('lyrics') ||
        title.contains('remix')) {
      score += 4;
    }

    return score;
  }

  /// Get direct audio stream URL candidates from YouTube (No ads, direct streams)
  Future<List<String>> getAudioStreamCandidates(String videoId) async {
    try {
      final manifest = await _yt.videos.streamsClient.getManifest(
        videoId,
        ytClients: [YoutubeApiClient.androidSdkless, YoutubeApiClient.ios],
      );

      final audioStreams = manifest.audioOnly;
      if (audioStreams.isEmpty) return [];

      final candidates = <String>[];
      final mp4Streams = audioStreams.where((s) => s.container.name == 'mp4').toList();
      if (mp4Streams.isNotEmpty) {
        candidates.add(mp4Streams.withHighestBitrate().url.toString());
      }

      final webmStreams = audioStreams.where((s) => s.container.name == 'webm').toList();
      if (webmStreams.isNotEmpty) {
        candidates.add(webmStreams.withHighestBitrate().url.toString());
      }

      if (candidates.isEmpty) {
        candidates.add(audioStreams.withHighestBitrate().url.toString());
      }

      return candidates;
    } catch (e) {
      print('Error getting audio stream candidates for $videoId: $e');
      return [];
    }
  }

  /// Get direct audio stream URL from YouTube (No ads, direct stream)
  Future<String?> getAudioStreamUrl(String videoId) async {
    final list = await getAudioStreamCandidates(videoId);
    return list.isNotEmpty ? list.first : null;
  }

  /// Get trending / featured individual music songs for the Home screen
  Future<List<SongModel>> getTrendingSongs() async {
    final queries = [
      'nhạc trẻ việt nam official music video',
      'vpop official music video mới nhất',
      'bài hát thịnh hành official mv',
      'sơn tùng m-tp tlinh hieuthuhai wrex official mv',
    ]..shuffle();
    final results = await searchSongs(queries.first, limit: 20);
    // Exclude chart-countdown compilation clips from Home trending carousel
    final filtered = results.where((s) {
      final t = s.title.toLowerCase();
      return !t.contains('top 10') &&
          !t.contains('top 20') &&
          !t.contains('top 30') &&
          !t.contains('top 50') &&
          !t.contains('most viewed') &&
          !t.contains('most streamed') &&
          !t.contains('bảng xếp hạng');
    }).toList();
    return filtered.isNotEmpty ? filtered : results;
  }

  /// Get curated songs by genre query
  Future<List<SongModel>> getSongsByGenre(String query, {int limit = 20}) async {
    return searchSongs(query, limit: limit);
  }

  /// Get related tracks for auto-play infinite radio
  Future<List<SongModel>> getRelatedSongs(String videoId, {int limit = 15}) async {
    try {
      final video = await _yt.videos.get(videoId);
      final relatedVideos = await _yt.videos.getRelatedVideos(video);
      final List<SongModel> songs = [];

      if (relatedVideos != null) {
        for (final item in relatedVideos) {
          if (!_isMusicSong(item)) continue;
          if (songs.any((s) => s.id == item.id.value)) continue;

          songs.add(_videoToSongModel(item));
          if (songs.length >= limit) break;
        }
      }

      if (songs.length < 5) {
        final artistQuery = video.author.replaceAll(' - Topic', '').trim();
        if (artistQuery.isNotEmpty) {
          final fallbackSongs = await searchSongs('$artistQuery official', limit: limit);
          for (final s in fallbackSongs) {
            if (s.id != videoId && !songs.any((x) => x.id == s.id)) {
              songs.add(s);
              if (songs.length >= limit) break;
            }
          }
        }
      }

      return songs;
    } catch (e) {
      print('Error fetching related songs for $videoId: $e');
      return [];
    }
  }

  /// Map SearchVideo object (from searchContent) to clean SongModel
  SongModel _searchVideoToSongModel(SearchVideo video) {
    final id = video.id.value;
    // Standard JPEG URL avoids YouTube ?sqp= AVIF responses unsupported by Flutter Image.network
    final thumb = 'https://i.ytimg.com/vi/$id/hqdefault.jpg';

    String artist = video.author;
    if (artist.endsWith(' - Topic')) {
      artist = artist.replaceAll(' - Topic', '');
    }

    return SongModel(
      id: id,
      title: _cleanTitle(video.title),
      artist: artist,
      duration: _parseDurationText(video.duration),
      thumbnailUrl: thumb,
      viewCount: video.viewCount,
    );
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
