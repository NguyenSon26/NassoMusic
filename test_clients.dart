import 'package:youtube_explode_dart/youtube_explode_dart.dart';

void main() async {
  final yt = YoutubeExplode();
  final clients = [
    YoutubeApiClient.androidSdkless,
    YoutubeApiClient.android,
    YoutubeApiClient.ios,
    YoutubeApiClient.tv,
    YoutubeApiClient.safari,
  ];

  for (final c in clients) {
    try {
      print('Testing client: ${c.payload['context']['client']['clientName']}');
      final manifest = await yt.videos.streamsClient.getManifest(
        'cthtCRmTcgA',
        ytClients: [c],
      );
      print('  Success! Streams count: ${manifest.audioOnly.length}');
      for (final a in manifest.audioOnly.take(2)) {
        print('  audio tag: ${a.tag}, bitrate: ${a.bitrate}, isThrottled: ${a.isThrottled}, url has n: ${a.url.queryParameters.containsKey("n")}');
        // Let's test a simple HEAD/GET with httpClient
        final res = await yt.videos.streamsClient.get(a).take(1).toList();
        print('  GOT CHUNK! length=${res.first.length}');
      }
    } catch(e) {
      print('  Failed client ${c.payload['context']['client']['clientName']}: $e');
    }
  }
  yt.close();
}
