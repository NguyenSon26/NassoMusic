import 'dart:async';
import 'dart:io';
import 'package:youtube_explode_dart/youtube_explode_dart.dart';

class LocalAudioProxy {
  static final LocalAudioProxy _instance = LocalAudioProxy._internal();
  factory LocalAudioProxy() => _instance;
  LocalAudioProxy._internal();

  HttpServer? _server;
  final HttpClient _client = HttpClient()..maxConnectionsPerHost = 20;
  late YoutubeExplode _yt;
  final Map<String, String> _resolvedUrlMap = {};

  int get port => _server?.port ?? 0;

  Future<void> start() async {
    if (_server != null) return;

    _yt = YoutubeExplode();
    _server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    _server!.listen(_handleRequest);
    print('LocalAudioProxy started on port ${_server!.port}');
  }

  String getStreamUrl(String videoId) {
    if (_server == null) {
      throw StateError('LocalAudioProxy server is not started yet');
    }
    return 'http://127.0.0.1:${_server!.port}/audio?id=$videoId';
  }

  Future<String?> _resolveStreamUrl(String videoId) async {
    try {
      final manifest = await _yt.videos.streamsClient.getManifest(
        videoId,
        ytClients: [YoutubeApiClient.androidSdkless, YoutubeApiClient.android],
      );

      // 1. Tag 18 (360p MP4 muxed) is YouTube's universal non-throttled progressive stream.
      // It contains standard AAC stereo audio track and supports unbounded Range requests
      // without 403 Forbidden or PO-token cutoffs. ExoPlayer plays its audio track natively.
      final tag18 = manifest.muxed.where((s) => s.tag == 18).firstOrNull;
      if (tag18 != null && tag18.url.toString().isNotEmpty) {
        print('Proxy: Selected Tag 18 universal stream for $videoId (${tag18.size.totalBytes} bytes)');
        return tag18.url.toString();
      }

      // 2. Any other muxed MP4 stream
      final muxedMp4 = manifest.muxed.where((s) => s.container.name == 'mp4').toList();
      if (muxedMp4.isNotEmpty) {
        final stream = muxedMp4.first;
        print('Proxy: Selected muxed mp4 stream tag ${stream.tag} for $videoId');
        return stream.url.toString();
      }

      // 3. Fallback: Audio-only streams
      final audioStreams = manifest.audioOnly;
      if (audioStreams.isNotEmpty) {
        final mp4 = audioStreams.where((s) => s.container.name == 'mp4').toList();
        if (mp4.isNotEmpty) {
          return mp4.withHighestBitrate().url.toString();
        }
        return audioStreams.withHighestBitrate().url.toString();
      }
    } catch (e) {
      print('Proxy _resolveStreamUrl error for $videoId: $e');
    }

    return null;
  }

  Future<void> _handleRequest(HttpRequest request) async {
    final videoId = request.uri.queryParameters['id'];
    if (videoId == null || videoId.isEmpty) {
      request.response.statusCode = HttpStatus.badRequest;
      await request.response.close();
      return;
    }

    try {
      String? streamUrl = _resolvedUrlMap[videoId];
      if (streamUrl == null) {
        streamUrl = await _resolveStreamUrl(videoId);
        if (streamUrl != null) {
          _resolvedUrlMap[videoId] = streamUrl;
        }
      }

      if (streamUrl == null) {
        print('Proxy: Could not resolve stream URL for $videoId');
        request.response.statusCode = HttpStatus.notFound;
        await request.response.close();
        return;
      }

      HttpClientResponse upstreamResp = await _fetchUpstream(streamUrl, request);
      if (upstreamResp.statusCode == 403) {
        print('Proxy received 403 for $videoId, refreshing stream URL...');
        _resolvedUrlMap.remove(videoId);
        streamUrl = await _resolveStreamUrl(videoId);
        if (streamUrl != null) {
          _resolvedUrlMap[videoId] = streamUrl;
          upstreamResp = await _fetchUpstream(streamUrl, request);
        }
      }

      request.response.statusCode = upstreamResp.statusCode;

      upstreamResp.headers.forEach((name, values) {
        if (name == HttpHeaders.contentLengthHeader ||
            name == HttpHeaders.contentRangeHeader ||
            name == HttpHeaders.acceptRangesHeader) {
          for (final val in values) {
            request.response.headers.add(name, val);
          }
        }
      });

      // Force audio/mp4 so ExoPlayer disables heavy hardware video decoders,
      // avoiding CPU starvation, AudioFlinger underruns, and crackling noise!
      request.response.headers.set(HttpHeaders.contentTypeHeader, 'audio/mp4');

      StreamSubscription<List<int>>? upstreamSub;
      bool isClosed = false;

      void cleanUp() {
        if (isClosed) return;
        isClosed = true;
        try {
          upstreamSub?.cancel();
        } catch (_) {}
        try {
          upstreamResp.detachSocket().then((s) => s.destroy()).catchError((_) {});
        } catch (_) {}
      }

      request.response.done.then((_) => cleanUp()).catchError((_) => cleanUp());

      upstreamSub = upstreamResp.listen(
        (data) {
          if (!isClosed) {
            try {
              request.response.add(data);
            } catch (_) {
              cleanUp();
            }
          }
        },
        onError: (e) {
          cleanUp();
          try {
            request.response.close();
          } catch (_) {}
        },
        onDone: () {
          cleanUp();
          try {
            request.response.close();
          } catch (_) {}
        },
        cancelOnError: true,
      );
    } catch (e) {
      print('Proxy request error: $e');
      try {
        request.response.statusCode = HttpStatus.internalServerError;
        await request.response.close();
      } catch (_) {}
    }
  }

  Future<HttpClientResponse> _fetchUpstream(String streamUrl, HttpRequest request) async {
    final uri = Uri.parse(streamUrl);
    final upstreamReq = await _client.getUrl(uri);

    final rangeHeader = request.headers.value(HttpHeaders.rangeHeader);
    if (rangeHeader != null) {
      upstreamReq.headers.set(HttpHeaders.rangeHeader, rangeHeader);
    }

    upstreamReq.headers.set(
      HttpHeaders.userAgentHeader,
      'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36',
    );
    upstreamReq.headers.set(HttpHeaders.refererHeader, 'https://www.youtube.com/');

    return await upstreamReq.close();
  }

  void stop() {
    _server?.close(force: true);
    _server = null;
    _yt.close();
  }
}
