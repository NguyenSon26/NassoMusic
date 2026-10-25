import 'dart:io';
import 'package:youtube_explode_dart/youtube_explode_dart.dart';

void main() async {
  final yt = YoutubeExplode();
  try {
    print('Testing YoutubeApiClient.ios without head probe...');
    final manifest = await yt.videos.streamsClient.getManifest('cthtCRmTcgA', ytClients: [YoutubeApiClient.ios]);
    print('iOS Audio streams count: ${manifest.audioOnly.length}');
    for (final s in manifest.audioOnly) {
      print('iOS audio tag: ${s.tag}, bitrate: ${s.bitrate}, container: ${s.container.name}, size: ${s.size.totalBytes}');
      
      final client = HttpClient();
      final req1 = await client.getUrl(s.url);
      final resp1 = await req1.close();
      print('Direct GET status: ${resp1.statusCode}');

      final req2 = await client.getUrl(s.url);
      req2.headers.set('Range', 'bytes=0-100000');
      final resp2 = await req2.close();
      print('Range 0-100k status: ${resp2.statusCode}');

      final req3 = await client.getUrl(s.url);
      req3.headers.set('Range', 'bytes=0-');
      final resp3 = await req3.close();
      print('Range 0- status: ${resp3.statusCode}');

      final req4 = await client.getUrl(s.url);
      req4.headers.set('Range', 'bytes=100000-200000');
      final resp4 = await req4.close();
      print('Range 100k-200k status: ${resp4.statusCode}');
      break;
    }
  } catch(e) {
    print('Error with iOS: $e');
  }
  yt.close();
}
