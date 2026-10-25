import 'dart:io';
import 'package:youtube_explode_dart/youtube_explode_dart.dart';

void main() async {
  final yt = YoutubeExplode();
  try {
    final manifest = await yt.videos.streamsClient.getManifest('cthtCRmTcgA', ytClients: [YoutubeApiClient.ios]);
    final s = manifest.audioOnly.first;

    final uas = [
      'com.google.ios.youtube/20.10.4 (iPhone16,2; U; CPU iOS 18_3_2 like Mac OS X;)',
      'Mozilla/5.0 (iPhone; CPU iPhone OS 17_5 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.5 Mobile/15E148 Safari/604.1',
    ];

    for (final ua in uas) {
      print('Testing UA: $ua');
      final client = HttpClient();
      bool ok = true;
      for (int i = 0; i < 6; i++) {
        int start = i * 128 * 1024;
        int end = start + 128 * 1024 - 1;
        final req = await client.getUrl(s.url);
        req.headers.set('Range', 'bytes=$start-$end');
        req.headers.set('User-Agent', ua);
        final resp = await req.close();
        print('  Chunk $i status: ${resp.statusCode}');
        if (resp.statusCode != 206) {
          ok = false;
          break;
        }
      }
      if (ok) {
        print('SUCCESS! ALL 6 CHUNKS WORK WITH $ua');
      }
    }
  } catch(e) {
    print('Error: $e');
  }
  yt.close();
}
