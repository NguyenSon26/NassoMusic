import 'dart:io';
import 'package:youtube_explode_dart/youtube_explode_dart.dart';

void main() async {
  final yt = YoutubeExplode();
  try {
    final manifest = await yt.videos.streamsClient.getManifest('cthtCRmTcgA', ytClients: [YoutubeApiClient.androidSdkless]);
    final stream = manifest.audioOnly.first;

    final client = HttpClient();
    for (final range in ['bytes=0-', 'bytes=0-1024', 'bytes=0-100000', 'bytes=0-1215040']) {
      final req = await client.getUrl(stream.url);
      req.headers.set('Range', range);
      final resp = await req.close();
      print('Range: "$range" => Status: ${resp.statusCode}, content-length: ${resp.contentLength}, content-range: ${resp.headers.value("content-range")}');
    }
  } catch(e) {
    print('Error: $e');
  }
  yt.close();
}
