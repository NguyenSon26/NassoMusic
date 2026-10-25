import 'dart:io';
import 'package:youtube_explode_dart/youtube_explode_dart.dart';

void main() async {
  final yt = YoutubeExplode();
  try {
    print('Testing video cthtCRmTcgA ...');
    var manifest = await yt.videos.streamsClient.getManifest('cthtCRmTcgA', ytClients: [YoutubeApiClient.androidSdkless]);
    var audioStreams = manifest.audioOnly;
    print('Audio streams found: ${audioStreams.length}');
    for (var s in audioStreams) {
      print('itag: ${s.tag}, container: ${s.container.name}, size: ${s.size.totalBytes}, bitrate: ${s.bitrate}');
      
      var client = HttpClient();
      var req = await client.getUrl(s.url);
      var resp = await req.close();
      print('Default HttpClient status: ${resp.statusCode}');
      
      var ytStream = yt.videos.streamsClient.get(s);
      try {
        var chunk = await ytStream.first;
        print('yt.videos.streamsClient.get first chunk size: ${chunk.length}');
      } catch(e) {
        print('ytStream error: $e');
      }
      break;
    }
  } catch(e) {
    print('Error: $e');
  }
  yt.close();
}
