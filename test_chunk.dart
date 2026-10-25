import 'dart:io';
import 'package:youtube_explode_dart/youtube_explode_dart.dart';

void main() async {
  final yt = YoutubeExplode();
  try {
    final manifest = await yt.videos.streamsClient.getManifest('cthtCRmTcgA', ytClients: [YoutubeApiClient.androidSdkless]);
    final stream = manifest.audioOnly.first;

    final client = HttpClient();
    for (final size in [256 * 1024, 512 * 1024, 1024 * 1024, 2 * 1024 * 1024, 5 * 1024 * 1024, 10 * 1024 * 1024]) {
      final req = await client.getUrl(stream.url);
      final end = (size - 1) < stream.size.totalBytes ? (size - 1) : stream.size.totalBytes - 1;
      req.headers.set('Range', 'bytes=0-$end');
      final resp = await req.close();
      print('Chunk size: ${size ~/ 1024} KB => Status: ${resp.statusCode}, content-length: ${resp.contentLength}');
    }
  } catch(e) {
    print('Error: $e');
  }
  yt.close();
}
