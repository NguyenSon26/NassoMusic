import 'dart:io';
import 'package:youtube_explode_dart/youtube_explode_dart.dart';

void main() async {
  final yt = YoutubeExplode();
  try {
    print('Testing tag 18 for cthtCRmTcgA...');
    final manifest = await yt.videos.streamsClient.getManifest('cthtCRmTcgA');
    final tag18 = manifest.muxed.where((s) => s.tag == 18).firstOrNull;
    if (tag18 != null) {
      print('cthtCRmTcgA HAS TAG 18! size: ${tag18.size.totalBytes}');
      final client = HttpClient();
      final req = await client.getUrl(tag18.url);
      req.headers.set('Range', 'bytes=0-1000000');
      final resp = await req.close();
      print('Status: ${resp.statusCode}, length: ${resp.contentLength}');
    } else {
      print('cthtCRmTcgA has muxed tags: ${manifest.muxed.map((s) => s.tag).toList()}');
    }
  } catch(e) {
    print('Error: $e');
  }
  yt.close();
}
