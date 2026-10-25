import 'dart:io';
import 'package:youtube_explode_dart/youtube_explode_dart.dart';

void main() async {
  final yt = YoutubeExplode();
  try {
    print('Testing tag 18 (Muxed MP4)...');
    final manifest = await yt.videos.streamsClient.getManifest('UlVp3okEBXM');
    final tag18 = manifest.muxed.firstWhere((s) => s.tag == 18);
    print('Tag 18 URL: ${tag18.url}');
    print('Tag 18 size: ${tag18.size.totalBytes}');
    
    final client = HttpClient();
    // Test 1: Full GET or Range 0-
    final req1 = await client.getUrl(tag18.url);
    req1.headers.set('Range', 'bytes=0-');
    final resp1 = await req1.close();
    print('Range 0- status: ${resp1.statusCode}, length: ${resp1.contentLength}');

    // Test 2: Sequential chunks
    int total = 0;
    for (int i = 0; i < 10; i++) {
      int start = i * 256 * 1024;
      int end = start + 256 * 1024 - 1;
      final req = await client.getUrl(tag18.url);
      req.headers.set('Range', 'bytes=$start-$end');
      final resp = await req.close();
      print('Chunk $i ($start-$end) => Status: ${resp.statusCode}');
      if (resp.statusCode == 206) {
        final b = await resp.fold<List<int>>([], (p, e) => p..addAll(e));
        total += b.length;
      } else {
        print('Aborted at $i');
        break;
      }
    }
    print('Successfully streamed $total bytes from tag 18!');
  } catch(e) {
    print('Error: $e');
  }
  yt.close();
}
